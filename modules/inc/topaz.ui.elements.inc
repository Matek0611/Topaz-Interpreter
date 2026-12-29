{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

function TopazUISvgLength(const AValue: String; ARelative,
  AFontSize: Double): Double; forward;
function TopazUISvgTokens(const AData: String): TStringArray; forward;
function CanvasPathBounds(const ACanvas: TTopazUIElementCanvas): TTopazUIRect; forward;

function TopazUISvgNumber(const AValue, ADefault: String): Double;
var
  S: String;
  E: Integer;
begin
  S := Trim(StringReplace(AValue, ',', '.', [rfReplaceAll]));
  Val(S, Result, E);
  if E > 0 then begin
    S := Copy(S, 1, E - 1);
    Val(S, Result, E);
  end;
  if E <> 0 then
    Result := StrToFloatDef(ADefault, 0);
end;

var
  TopazUISvgGray: Boolean = False;
  TopazUISvgOuterScale: Double = 1;
  TopazUISvgUnit: Double = 1;
  TopazUISvgPen: Integer = 1;
  TopazUISvgSnapping: Boolean = False;

function TopazUISvgParseColor(const AValue, ADefault: String): TTopazUIColor;
var
  S: String;
  N: QWord;
begin
  S := LowerCase(Trim(AValue));
  if S = 'none' then
    exit(0);
  if S = 'transparent' then
    exit(0);
  if S = 'black' then
    exit($000000FF);
  if S = 'white' then
    exit($FFFFFFFF);
  if (Length(S) >= 1) and (S[1] = '#') then begin
    Delete(S, 1, 1);
    case Length(S) of
      3: S := S[1] + S[1] + S[2] + S[2] + S[3] + S[3] + 'FF';
      6: S += 'FF';
      8: ;
    else
      exit(TopazUISvgParseColor(ADefault, ''));
    end;
    Val('$' + S, N, Result);
    if Result = 0 then
      exit(TTopazUIColor(N));
  end;
  Result := TopazUISvgParseColor(ADefault, '#000000');
end;

function TopazUISvgColor(const AValue, ADefault: String): TTopazUIColor;
var
  Level: LongWord;
begin
  Result := TopazUISvgParseColor(AValue, ADefault);
  if TopazUISvgGray and (Result <> 0) then begin
    Level := (((Result shr 24) and $FF) * 3 + ((Result shr 16) and $FF) * 6 +
      ((Result shr 8) and $FF)) div 10;
    Result := (Level shl 24) or (Level shl 16) or (Level shl 8) or (Result and $FF);
  end;
end;

procedure TopazUISvgStyle(ANode: TDOMElement; AName: String;
  var AValue: String);
var
  Properties, Pair: TStringList;
  I: Integer;
begin
  Properties := TStringList.Create;
  Pair := TStringList.Create;
  try
    Properties.Delimiter := ';';
    Properties.StrictDelimiter := True;
    Properties.DelimitedText := String(ANode.getAttribute('style'));
    Pair.Delimiter := ':';
    Pair.StrictDelimiter := True;
    for I := 0 to Properties.Count - 1 do begin
      Pair.DelimitedText := Trim(Properties[I]);
      if (Pair.Count >= 2) and (LowerCase(Trim(Pair[0])) = AName) then
        AValue := Trim(Pair[1]);
    end;
  finally
    Pair.Free;
    Properties.Free;
  end;
end;

function TopazUISvgStyleValue(ANode: TDOMElement; const AName,
  ADefault: String): String;
begin
  Result := String(ANode.getAttribute(UnicodeString(AName)));
  TopazUISvgStyle(ANode, AName, Result);
  if Result = '' then
    Result := ADefault;
end;

function TopazUISvgInheritedValue(ANode: TDOMElement; const AName,
  ADefault: String): String;
var
  Node: TDOMNode;
  Element: TDOMElement;
  Value: String;
begin
  Node := ANode;
  while Assigned(Node) and (Node.NodeType = ELEMENT_NODE) do begin
    Element := TDOMElement(Node);
    Value := String(Element.getAttribute(UnicodeString(AName)));
    TopazUISvgStyle(Element, AName, Value);
    if Value <> '' then
      exit(Value);
    Node := Node.ParentNode;
  end;
  Result := ADefault;
end;

function TopazUISvgReference(const AValue: String): String;
var P, Q: SizeInt;
begin
  P := Pos('url(#', LowerCase(AValue));
  if P = 0 then
    exit('');
  Q := Pos(')', Copy(AValue, P + 5, MaxInt));
  if Q = 0 then
    exit('');
  Result := Copy(AValue, P + 5, Q - 1);
end;

function TopazUISvgFindID(ANode: TDOMElement; const AID: String): TDOMElement;
var I: SizeInt; Child: TDOMNode;
begin
  Result := nil;
  if String(ANode.getAttribute('id')) = AID then
    exit(ANode);
  for I := 0 to ANode.ChildNodes.Count - 1 do begin
    Child := ANode.ChildNodes[I];
    if Child.NodeType = ELEMENT_NODE then begin
      Result := TopazUISvgFindID(TDOMElement(Child), AID);
      if Assigned(Result) then
        exit;
    end;
  end;
end;

function TopazUISvgOpacity(const AValue: String; ADefault: Double = 1): Double;
begin
  Result := Math.Max(0, Math.Min(1, TopazUISvgNumber(AValue, FloatToStr(ADefault))));
end;

function TopazUISvgScaleAlpha(AColor: TTopazUIColor; AOpacity: Double): TTopazUIColor;
begin
  Result := (AColor and $FFFFFF00) or Round((AColor and $FF) * AOpacity);
end;

procedure TopazUISvgTransform(var ACanvas: TTopazUIElementCanvas; const AValue: String);
var
  S: String;
  I, P, Q: SizeInt;
  Name: String;
  Values: TStringList;
  V: array[0..5] of Double;
begin
  S := AValue;
  P := Pos('(', S);
  while P > 0 do begin
    Name := LowerCase(Trim(Copy(S, 1, P - 1)));
    Delete(S, 1, P);
    Q := Pos(')', S);
    if Q = 0 then
      exit;
    Values := TStringList.Create;
    try
      Values.Delimiter := ' ';
      Values.StrictDelimiter := True;
      Values.DelimitedText := StringReplace(Copy(S, 1, Q - 1), ',', ' ', [rfReplaceAll]);
      for I := 0 to High(V) do
        V[I] := 0;
      for I := 0 to Values.Count - 1 do
        if I <= High(V) then
          V[I] := TopazUISvgNumber(Values[I], '0');
      if Name = 'matrix' then
        ACanvas.Transform(V[0], V[1], V[2], V[3], V[4], V[5])
      else if Name = 'translate' then
        ACanvas.Translate(V[0], V[1])
      else if Name = 'scale' then begin
        if Values.Count < 2 then
          V[1] := V[0];
        ACanvas.ScaleBy(V[0], V[1]);
      end else if Name = 'rotate' then begin
        if Values.Count > 2 then begin
          ACanvas.Translate(V[1], V[2]);
          ACanvas.Rotate(DegToRad(V[0]));
          ACanvas.Translate(-V[1], -V[2]);
        end else
          ACanvas.Rotate(DegToRad(V[0]));
      end else if Name = 'skewx' then
        ACanvas.Transform(1, 0, Tan(DegToRad(V[0])), 1, 0, 0)
      else if Name = 'skewy' then
        ACanvas.Transform(1, Tan(DegToRad(V[0])), 0, 1, 0, 0);
    finally
      Values.Free;
    end;
    Delete(S, 1, Q);
    P := Pos('(', S);
  end;
end;

procedure TopazUISvgText(var ACanvas: TTopazUIElementCanvas;
  ANode: TDOMElement; const AFill, AFontFamily: String; AFontSize: Double);
var
  Block: TTopazUIElementTextBlock;
  Part: TTopazUIElementText;
  X, Y, Size, W: Double;
begin
  Block.Init;
  Part.Init;
  Part.Content := UnicodeString(ANode.TextContent);
  Part.Color := TopazUISvgColor(AFill, '#000000');
  Part.Visible := True;
  Part.VerticalPosition := tpEnd;
  Size := TopazUISvgLength(
    TopazUISvgInheritedValue(ANode, 'font-size', FloatToStr(AFontSize)),
    AFontSize, AFontSize);
  if Size > 0 then
    Part.Font.Size := Size;
  Part.Font.Name := UnicodeString(
    TopazUISvgInheritedValue(ANode, 'font-family', AFontFamily));
  Block.AddText(Part);
  X := TopazUISvgLength(TopazUISvgInheritedValue(ANode, 'x', '0'),
    ACanvas.Width, Size);
  Y := TopazUISvgLength(TopazUISvgInheritedValue(ANode, 'y', '0'),
    ACanvas.Height, Size);
  X += TopazUISvgNumber(String(ANode.getAttribute('dx')), '0');
  Y += TopazUISvgNumber(String(ANode.getAttribute('dy')), '0');
  W := Math.Max(Size, TopazUIMeasureText(Block, 0).X);
  ACanvas.DrawText(Block, TTopazUIRect.Bounds(X, Y - Size * 1.25, W + 2, Size * 1.5));
end;

procedure TopazUISvgLineStyle(var ACanvas: TTopazUIElementCanvas;
  ANode: TDOMElement; AWidth: Double);
var
  Cap, Join: Byte;
  S: String;
  Tokens: TStringArray;
  Dashes: array of Single;
  I: SizeInt;
begin
  S := TopazUISvgInheritedValue(ANode, 'stroke-linecap', 'butt');
  if S = 'round' then
    Cap := 2
  else if S = 'square' then
    Cap := 1
  else
    Cap := 0;
  S := TopazUISvgInheritedValue(ANode, 'stroke-linejoin', 'miter');
  if S = 'round' then
    Join := 2
  else if S = 'bevel' then
    Join := 1
  else
    Join := 0;
  S := TopazUISvgInheritedValue(ANode, 'stroke-dasharray', 'none');
  if S <> 'none' then begin
    Tokens := TopazUISvgTokens(S);
    SetLength(Dashes, Length(Tokens));
    for I := 0 to High(Tokens) do
      Dashes[I] := Math.Max(0, TopazUISvgNumber(Tokens[I], '0'));
  end;
  ACanvas.SetStrokeStyle(Cap, Join, Dashes);
end;

function TopazUISvgTokens(const AData: String): TStringArray;
var
  I: SizeInt;
  C: Char;
  Token: String;

  procedure AddToken;
  begin
    Token := Trim(Token);
    if Token <> '' then begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := Token;
      Token := '';
    end;
  end;
begin
  Result := nil;
  Token := '';
  I := 1;
  while I <= Length(AData) do begin
    C := AData[I];
    if C in [' ', #9, #10, #13, ','] then
      AddToken
    else if C in ['A'..'Z', 'a'..'z'] then begin
      AddToken;
      Token := C;
      AddToken;
    end else if (C in ['+', '-']) and (Token <> '') and
      (UpCase(Token[Length(Token)]) <> 'E') then begin
      AddToken;
      Token := C;
    end else
      Token += C;
    Inc(I);
  end;
  AddToken;
end;

function TopazUISvgNext(const ATokens: TStringArray; var AIndex: SizeInt): Double;
begin
  if AIndex >= Length(ATokens) then
    exit(0);
  Result := TopazUISvgNumber(ATokens[AIndex], '0');
  Inc(AIndex);
end;

procedure TopazUISvgAddArc(var ACanvas: TTopazUIElementCanvas;
  AX1, AY1, AX2, AY2, ARX, ARY, ARotation: Double; ALarge, ASweep: Boolean);
var
  CosP, SinP, DX, DY, XP, YP, Lambda, RX2, RY2, Numerator, Denominator,
  Coef, CXP, CYP, CX, CY, StartAngle, EndAngle, Delta, Segment, K,
  A0, A1, X0, Y0, XE, YE: Double;
  I, Count: Integer;

  function MapX(AAngle: Double): Double;
  begin
    Result := CX + CosP * ARX * Cos(AAngle) - SinP * ARY * Sin(AAngle);
  end;

  function MapY(AAngle: Double): Double;
  begin
    Result := CY + SinP * ARX * Cos(AAngle) + CosP * ARY * Sin(AAngle);
  end;

  function DerivativeX(AAngle: Double): Double;
  begin
    Result := -CosP * ARX * Sin(AAngle) - SinP * ARY * Cos(AAngle);
  end;

  function DerivativeY(AAngle: Double): Double;
  begin
    Result := -SinP * ARX * Sin(AAngle) + CosP * ARY * Cos(AAngle);
  end;
begin
  ARX := Abs(ARX);
  ARY := Abs(ARY);
  if (ARX = 0) or (ARY = 0) then begin
    ACanvas.LineTo(AX2, AY2);
    exit;
  end;
  CosP := Cos(DegToRad(ARotation));
  SinP := Sin(DegToRad(ARotation));
  DX := (AX1 - AX2) / 2;
  DY := (AY1 - AY2) / 2;
  XP := CosP * DX + SinP * DY;
  YP := -SinP * DX + CosP * DY;
  RX2 := ARX * ARX;
  RY2 := ARY * ARY;
  Lambda := XP * XP / RX2 + YP * YP / RY2;
  if Lambda > 1 then begin
    Lambda := Sqrt(Lambda);
    ARX *= Lambda;
    ARY *= Lambda;
    RX2 := ARX * ARX;
    RY2 := ARY * ARY;
  end;
  Numerator := RX2 * RY2 - RX2 * YP * YP - RY2 * XP * XP;
  Denominator := RX2 * YP * YP + RY2 * XP * XP;
  if Denominator = 0 then begin
    ACanvas.LineTo(AX2, AY2);
    exit;
  end;
  Coef := Sqrt(Math.Max(0, Numerator / Denominator));
  if ALarge = ASweep then
    Coef := -Coef;
  CXP := Coef * ARX * YP / ARY;
  CYP := -Coef * ARY * XP / ARX;
  CX := CosP * CXP - SinP * CYP + (AX1 + AX2) / 2;
  CY := SinP * CXP + CosP * CYP + (AY1 + AY2) / 2;
  StartAngle := ArcTan2((YP - CYP) / ARY, (XP - CXP) / ARX);
  EndAngle := ArcTan2((-YP - CYP) / ARY, (-XP - CXP) / ARX);
  Delta := EndAngle - StartAngle;
  if ASweep and (Delta < 0) then
    Delta += 2 * Pi
  else if (not ASweep) and (Delta > 0) then
    Delta -= 2 * Pi;
  Count := Math.Max(1, Ceil(Abs(Delta) / (Pi / 2)));
  Segment := Delta / Count;
  A0 := StartAngle;
  X0 := MapX(A0);
  Y0 := MapY(A0);
  if (Abs(X0 - AX1) > 0.001) or (Abs(Y0 - AY1) > 0.001) then
    ACanvas.LineTo(X0, Y0);
  for I := 1 to Count do begin
    A1 := StartAngle + Segment * I;
    K := 4 / 3 * Tan((A1 - A0) / 4);
    XE := MapX(A1);
    YE := MapY(A1);
    ACanvas.CurveTo(X0 + K * DerivativeX(A0), Y0 + K * DerivativeY(A0),
      XE - K * DerivativeX(A1), YE - K * DerivativeY(A1), XE, YE);
    A0 := A1;
    X0 := XE;
    Y0 := YE;
  end;
end;

function TopazUISvgSnap(AValue: Double): Double;
begin
  if not TopazUISvgSnapping then
    exit(AValue);
  if Odd(TopazUISvgPen) then
    Result := (Floor(AValue * TopazUISvgUnit + 0.01) + 0.5) / TopazUISvgUnit
  else
    Result := Round(AValue * TopazUISvgUnit) / TopazUISvgUnit;
end;

procedure TopazUISvgPath(var ACanvas: TTopazUIElementCanvas; const AData: String);
var
  Tokens: TStringArray;
  I: SizeInt;
  Command, Previous: Char;
  X, Y, X1, Y1, X2, Y2, StartX, StartY, RX, RY, Rotation: Double;
  Relative, Large, Sweep: Boolean;
begin
  Tokens := TopazUISvgTokens(AData);
  ACanvas.BeginPath;
  I := 0;
  X := 0;
  Y := 0;
  StartX := 0;
  StartY := 0;
  X1 := 0;
  Y1 := 0;
  X2 := 0;
  Y2 := 0;
  Command := #0;
  Previous := #0;
  while I < Length(Tokens) do begin
    if (Length(Tokens[I]) = 1) and (Tokens[I][1] in
      ['M', 'm', 'L', 'l', 'H', 'h', 'V', 'v', 'C', 'c', 'S', 's',
       'Q', 'q', 'T', 't', 'A', 'a', 'Z', 'z']) then begin
      Command := Tokens[I][1];
      Inc(I);
      if Command in ['Z', 'z'] then begin
        ACanvas.ClosePath;
        X := StartX;
        Y := StartY;
        Previous := Command;
        continue;
      end;
    end;
    if Command = #0 then
      break;
    Relative := Command in ['a'..'z'];
    case UpCase(Command) of
      'M': begin
        X := TopazUISvgNext(Tokens, I) + IfThen(Relative, X, 0);
        Y := TopazUISvgNext(Tokens, I) + IfThen(Relative, Y, 0);
        ACanvas.MoveTo(TopazUISvgSnap(X), TopazUISvgSnap(Y));
        StartX := X;
        StartY := Y;
        if Relative then
          Command := 'l'
        else
          Command := 'L';
      end;
      'L': begin
        X := TopazUISvgNext(Tokens, I) + IfThen(Relative, X, 0);
        Y := TopazUISvgNext(Tokens, I) + IfThen(Relative, Y, 0);
        ACanvas.LineTo(TopazUISvgSnap(X), TopazUISvgSnap(Y));
      end;
      'H': begin
        X := TopazUISvgNext(Tokens, I) + IfThen(Relative, X, 0);
        ACanvas.LineTo(TopazUISvgSnap(X), TopazUISvgSnap(Y));
      end;
      'V': begin
        Y := TopazUISvgNext(Tokens, I) + IfThen(Relative, Y, 0);
        ACanvas.LineTo(TopazUISvgSnap(X), TopazUISvgSnap(Y));
      end;
      'C': begin
        X1 := TopazUISvgNext(Tokens, I) + IfThen(Relative, X, 0);
        Y1 := TopazUISvgNext(Tokens, I) + IfThen(Relative, Y, 0);
        X2 := TopazUISvgNext(Tokens, I) + IfThen(Relative, X, 0);
        Y2 := TopazUISvgNext(Tokens, I) + IfThen(Relative, Y, 0);
        X := TopazUISvgNext(Tokens, I) + IfThen(Relative, X, 0);
        Y := TopazUISvgNext(Tokens, I) + IfThen(Relative, Y, 0);
        ACanvas.CurveTo(X1, Y1, X2, Y2, TopazUISvgSnap(X), TopazUISvgSnap(Y));
      end;
      'S': begin
        if Previous in ['C', 'S', 'c', 's'] then begin
          X1 := 2 * X - X2;
          Y1 := 2 * Y - Y2;
        end else begin
          X1 := X;
          Y1 := Y;
        end;
        X2 := TopazUISvgNext(Tokens, I) + IfThen(Relative, X, 0);
        Y2 := TopazUISvgNext(Tokens, I) + IfThen(Relative, Y, 0);
        X := TopazUISvgNext(Tokens, I) + IfThen(Relative, X, 0);
        Y := TopazUISvgNext(Tokens, I) + IfThen(Relative, Y, 0);
        ACanvas.CurveTo(X1, Y1, X2, Y2, TopazUISvgSnap(X), TopazUISvgSnap(Y));
      end;
      'Q': begin
        X1 := TopazUISvgNext(Tokens, I) + IfThen(Relative, X, 0);
        Y1 := TopazUISvgNext(Tokens, I) + IfThen(Relative, Y, 0);
        X := TopazUISvgNext(Tokens, I) + IfThen(Relative, X, 0);
        Y := TopazUISvgNext(Tokens, I) + IfThen(Relative, Y, 0);
        ACanvas.QuadTo(X1, Y1, TopazUISvgSnap(X), TopazUISvgSnap(Y));
      end;
      'T': begin
        if Previous in ['Q', 'T', 'q', 't'] then begin
          X1 := 2 * X - X1;
          Y1 := 2 * Y - Y1;
        end else begin
          X1 := X;
          Y1 := Y;
        end;
        X := TopazUISvgNext(Tokens, I) + IfThen(Relative, X, 0);
        Y := TopazUISvgNext(Tokens, I) + IfThen(Relative, Y, 0);
        ACanvas.QuadTo(X1, Y1, TopazUISvgSnap(X), TopazUISvgSnap(Y));
      end;
      'A': begin
        RX := TopazUISvgNext(Tokens, I);
        RY := TopazUISvgNext(Tokens, I);
        Rotation := TopazUISvgNext(Tokens, I);
        Large := TopazUISvgNext(Tokens, I) <> 0;
        Sweep := TopazUISvgNext(Tokens, I) <> 0;
        X2 := TopazUISvgNext(Tokens, I) + IfThen(Relative, X, 0);
        Y2 := TopazUISvgNext(Tokens, I) + IfThen(Relative, Y, 0);
        TopazUISvgAddArc(ACanvas, X, Y, X2, Y2, RX, RY, Rotation, Large, Sweep);
        X := X2;
        Y := Y2;
      end;
    end;
    Previous := Command;
  end;
end;

procedure TopazUISvgPoints(var ACanvas: TTopazUIElementCanvas;
  const APoints: String; AClose: Boolean);
var
  Tokens: TStringArray;
  I: SizeInt;
begin
  Tokens := TopazUISvgTokens(APoints);
  if Length(Tokens) < 2 then
    exit;
  ACanvas.BeginPath;
  ACanvas.MoveTo(TopazUISvgNumber(Tokens[0], '0'),
    TopazUISvgNumber(Tokens[1], '0'));
  I := 2;
  while I + 1 < Length(Tokens) do begin
    ACanvas.LineTo(TopazUISvgNumber(Tokens[I], '0'),
      TopazUISvgNumber(Tokens[I + 1], '0'));
    Inc(I, 2);
  end;
  if AClose then
    ACanvas.ClosePath;
end;

procedure TopazUIDrawSvgNode(var ACanvas: TTopazUIElementCanvas;
  ARoot, ANode: TDOMElement; const AFill, AStroke, AFontFamily, AColor: String;
  AStrokeWidth, AOpacity, AViewportWidth, AViewportHeight,
  AFontSize: Double; AVisible: Boolean = True); forward;

function TopazUISvgLength(const AValue: String; ARelative,
  AFontSize: Double): Double;
var S, UnitName: String; Value: Double;
begin
  S := LowerCase(Trim(AValue));
  if S = '' then
    exit(0);
  if Pos('%', S) > 0 then
    exit(TopazUISvgNumber(Copy(S, 1, Pos('%', S) - 1), '0') * ARelative / 100);
  if (Length(S) > 2) and (Copy(S, Length(S) - 2, 3) = 'rem') then begin
    Value := TopazUISvgNumber(Copy(S, 1, Length(S) - 3), '0');
    exit(Value * 12);
  end;
  if Length(S) > 1 then
    UnitName := Copy(S, Length(S) - 1, 2)
  else
    UnitName := '';
  case UnitName of
    'px': exit(TopazUISvgNumber(Copy(S, 1, Length(S) - 2), '0'));
    'em': exit(TopazUISvgNumber(Copy(S, 1, Length(S) - 2), '0') * AFontSize);
    'ex': exit(TopazUISvgNumber(Copy(S, 1, Length(S) - 2), '0') * AFontSize / 2);
  end;
  Result := TopazUISvgNumber(S, '0');
end;

function TopazUISvgBrush(ARoot: TDOMElement; const APaint: String;
  AOpacity: Double; out ABrush: TTopazUIElementShapeBrush): Boolean;
var
  ID, Name: String;
  Def, Stop: TDOMElement;
  Child: TDOMNode;
  I: SizeInt;
  Position: Double;
  Color: TTopazUIColor;
begin
  ID := TopazUISvgReference(APaint);
  if ID = '' then begin
    ABrush.SetSolid(TopazUISvgScaleAlpha(
      TopazUISvgColor(APaint, '#000000'), AOpacity));
    exit(APaint <> 'none');
  end;
  Def := TopazUISvgFindID(ARoot, ID);
  if not Assigned(Def) then
    exit(False);
  Name := LowerCase(String(Def.TagName));
  if (Name <> 'lineargradient') and (Name <> 'radialgradient') then
    exit(False);
  ABrush.Init;
  ABrush.Kind := bkGradient;
  ABrush.Radial := Name = 'radialgradient';
  if ABrush.Radial then
    ABrush.Angle := 0
  else
    ABrush.Angle := RadToDeg(ArcTan2(
      TopazUISvgNumber(String(Def.getAttribute('y2')), '0') -
      TopazUISvgNumber(String(Def.getAttribute('y1')), '0'),
      TopazUISvgNumber(String(Def.getAttribute('x2')), '1') -
      TopazUISvgNumber(String(Def.getAttribute('x1')), '0')));
  for I := 0 to Def.ChildNodes.Count - 1 do begin
    Child := Def.ChildNodes[I];
    if (Child.NodeType <> ELEMENT_NODE) or
      (LowerCase(String(TDOMElement(Child).TagName)) <> 'stop') then
      continue;
    Stop := TDOMElement(Child);
    Position := TopazUISvgNumber(String(Stop.getAttribute('offset')), '0');
    if Pos('%', String(Stop.getAttribute('offset'))) > 0 then
      Position /= 100;
    Color := TopazUISvgColor(TopazUISvgStyleValue(Stop, 'stop-color', '#000000'), '#000000');
    Color := TopazUISvgScaleAlpha(Color,
      TopazUISvgOpacity(TopazUISvgStyleValue(Stop, 'stop-opacity', '1')) *
      AOpacity);
    ABrush.AddStop(Position, Color);
  end;
  Result := ABrush.StopCount > 0;
end;

procedure TopazUISvgShapePath(var ACanvas: TTopazUIElementCanvas;
  ANode: TDOMElement);
var
  Name: String;
  X, Y, W, H, K: Double;
begin
  Name := LowerCase(String(ANode.TagName));
  ACanvas.BeginPath;
  if Name = 'path' then
    TopazUISvgPath(ACanvas, String(ANode.getAttribute('d')))
  else if (Name = 'polygon') or (Name = 'polyline') then
    TopazUISvgPoints(ACanvas, String(ANode.getAttribute('points')), Name = 'polygon')
  else if Name = 'rect' then begin
    X := TopazUISvgNumber(String(ANode.getAttribute('x')), '0');
    Y := TopazUISvgNumber(String(ANode.getAttribute('y')), '0');
    W := TopazUISvgNumber(String(ANode.getAttribute('width')), '0');
    H := TopazUISvgNumber(String(ANode.getAttribute('height')), '0');
    ACanvas.MoveTo(X, Y);
    ACanvas.LineTo(X + W, Y);
    ACanvas.LineTo(X + W, Y + H);
    ACanvas.LineTo(X, Y + H);
    ACanvas.ClosePath;
  end else if (Name = 'circle') or (Name = 'ellipse') then begin
    X := TopazUISvgNumber(String(ANode.getAttribute('cx')), '0');
    Y := TopazUISvgNumber(String(ANode.getAttribute('cy')), '0');
    if Name = 'circle' then begin
      W := TopazUISvgNumber(String(ANode.getAttribute('r')), '0');
      H := W;
    end else begin
      W := TopazUISvgNumber(String(ANode.getAttribute('rx')), '0');
      H := TopazUISvgNumber(String(ANode.getAttribute('ry')), '0');
    end;
    K := 0.5522847498;
    ACanvas.MoveTo(X + W, Y);
    ACanvas.CurveTo(X + W, Y + K * H, X + K * W, Y + H, X, Y + H);
    ACanvas.CurveTo(X - K * W, Y + H, X - W, Y + K * H, X - W, Y);
    ACanvas.CurveTo(X - W, Y - K * H, X - K * W, Y - H, X, Y - H);
    ACanvas.CurveTo(X + K * W, Y - H, X + W, Y - K * H, X + W, Y);
    ACanvas.ClosePath;
  end;
end;

procedure TopazUISvgPatternPaint(var ACanvas: TTopazUIElementCanvas;
  ARoot, ANode, APattern: TDOMElement; AOpacity, AFontSize: Double;
  AFill, AStroke, AFontFamily, AColor: String);
var
  Tile: Pointer;
  Bounds: TTopazUIRect;
  W, H, X, Y: Double;
  I: SizeInt;
  Child: TDOMNode;
begin
  W := TopazUISvgLength(String(APattern.getAttribute('width')),
    ACanvas.Width, AFontSize);
  H := TopazUISvgLength(String(APattern.getAttribute('height')),
    ACanvas.Height, AFontSize);
  if (W <= 0) or (H <= 0) then
    exit;
  Tile := TopazUICreateImage(Ceil(W), Ceil(H));
  try
    for I := 0 to APattern.ChildNodes.Count - 1 do begin
      Child := APattern.ChildNodes[I];
      if Child.NodeType = ELEMENT_NODE then
        TopazUIDrawSvgNode(TopazUIImageCanvas(Tile)^, ARoot,
          TDOMElement(Child),
          TopazUISvgInheritedValue(APattern, 'fill', '#000000'),
          TopazUISvgInheritedValue(APattern, 'stroke', 'none'),
          AFontFamily, AColor, 1,
          AOpacity, W, H, AFontSize);
    end;
    TopazUISvgShapePath(ACanvas, ANode);
    if Length(ACanvas.Path) = 0 then
      exit;
    Bounds := CanvasPathBounds(ACanvas);
    ACanvas.Save;
    ACanvas.ClipPath;
    TopazUIImageFlush(Tile);
    X := Floor(Bounds.Left / W) * W;
    while X < Bounds.Right do begin
      Y := Floor(Bounds.Top / H) * H;
      while Y < Bounds.Bottom do begin
        ACanvas.DrawImage(Tile, TTopazUIRect.Bounds(X, Y, W, H), 1);
        Y += H;
      end;
      X += W;
    end;
    ACanvas.Restore;
  finally
    TopazUIFreeImage(Tile);
  end;
end;

procedure TopazUISvgClipNode(var ACanvas: TTopazUIElementCanvas;
  ARoot, ANode: TDOMElement);
var
  Name: String;
  X, Y, W, H, R: Double;
  I: SizeInt;
  Child: TDOMNode;
begin
  Name := LowerCase(String(ANode.TagName));
  if Name = 'path' then begin
    TopazUISvgPath(ACanvas, String(ANode.getAttribute('d')));
    ACanvas.ClipPath;
  end else if Name = 'rect' then begin
    X := TopazUISvgLength(String(ANode.getAttribute('x')), ACanvas.Width, 12);
    Y := TopazUISvgLength(String(ANode.getAttribute('y')), ACanvas.Height, 12);
    W := TopazUISvgLength(String(ANode.getAttribute('width')), ACanvas.Width, 12);
    H := TopazUISvgLength(String(ANode.getAttribute('height')), ACanvas.Height, 12);
    R := TopazUISvgLength(String(ANode.getAttribute('rx')),
      Math.Min(ACanvas.Width, ACanvas.Height), 12);
    if R > 0 then
      ACanvas.ClipRoundRect(TTopazUIRect.Bounds(X, Y, W, H), R)
    else
      ACanvas.ClipRect(TTopazUIRect.Bounds(X, Y, W, H));
  end else if (Name = 'polygon') or (Name = 'polyline') then begin
    TopazUISvgPoints(ACanvas, String(ANode.getAttribute('points')), True);
    ACanvas.ClipPath;
  end else if (Name = 'circle') or (Name = 'ellipse') then begin
    X := TopazUISvgNumber(String(ANode.getAttribute('cx')), '0');
    Y := TopazUISvgNumber(String(ANode.getAttribute('cy')), '0');
    if Name = 'circle' then begin
      R := TopazUISvgNumber(String(ANode.getAttribute('r')), '0');
      W := R;
      H := R;
    end else begin
      W := TopazUISvgNumber(String(ANode.getAttribute('rx')), '0');
      H := TopazUISvgNumber(String(ANode.getAttribute('ry')), '0');
    end;
    ACanvas.BeginPath;
    ACanvas.MoveTo(X + W, Y);
    ACanvas.ArcTo(X, Y, W, 0, Pi / 2);
    ACanvas.ArcTo(X, Y, W, Pi / 2, Pi);
    ACanvas.ArcTo(X, Y, W, Pi, 3 * Pi / 2);
    ACanvas.ArcTo(X, Y, W, 3 * Pi / 2, 2 * Pi);
    ACanvas.ClosePath;
    ACanvas.ClipPath;
  end;
  for I := 0 to ANode.ChildNodes.Count - 1 do begin
    Child := ANode.ChildNodes[I];
    if Child.NodeType = ELEMENT_NODE then
      TopazUISvgClipNode(ACanvas, ARoot, TDOMElement(Child));
  end;
end;

procedure TopazUISvgFilter(var ACanvas: TTopazUIElementCanvas;
  AFilter: TDOMElement);
var
  I: SizeInt;
  Child: TDOMNode;
  Name, ColorText: String;
  Blur, DX, DY, Opacity: Double;
  Color: TTopazUIColor;
begin
  Blur := 0;
  DX := 0;
  DY := 0;
  Opacity := 0.35;
  Color := $00000066;
  for I := 0 to AFilter.ChildNodes.Count - 1 do begin
    Child := AFilter.ChildNodes[I];
    if Child.NodeType <> ELEMENT_NODE then
      continue;
    Name := LowerCase(String(TDOMElement(Child).TagName));
    if Name = 'fegaussianblur' then
      Blur := TopazUISvgLength(String(TDOMElement(Child).getAttribute('stddeviation')),
        Math.Max(ACanvas.Width, ACanvas.Height), 12);
    if Name = 'fedropshadow' then begin
      Blur := TopazUISvgLength(String(TDOMElement(Child).getAttribute('stddeviation')),
        Math.Max(ACanvas.Width, ACanvas.Height), 12);
      DX := TopazUISvgNumber(String(TDOMElement(Child).getAttribute('dx')), '0');
      DY := TopazUISvgNumber(String(TDOMElement(Child).getAttribute('dy')), '0');
      ColorText := String(TDOMElement(Child).getAttribute('flood-color'));
      if ColorText = '' then
        ColorText := '#000000';
      Opacity := TopazUISvgOpacity(
        String(TDOMElement(Child).getAttribute('flood-opacity')), 0.35);
      Color := TopazUISvgScaleAlpha(TopazUISvgColor(ColorText, '#000000'), Opacity);
    end;
    if Name = 'feoffset' then begin
      DX := TopazUISvgNumber(String(TDOMElement(Child).getAttribute('dx')), '0');
      DY := TopazUISvgNumber(String(TDOMElement(Child).getAttribute('dy')), '0');
    end;
  end;
  if (Blur > 0) or (DX <> 0) or (DY <> 0) then
    ACanvas.SetShadow(Color, Blur, DX, DY);
end;

procedure TopazUISvgApplyMask(var ACanvas: TTopazUIElementCanvas;
  ARoot, AMask: TDOMElement; AViewportWidth, AViewportHeight,
  AOpacity, AFontSize: Double; const AFontFamily, AColor: String);
var
  Mask: Pointer;
  Child: TDOMNode;
  I: SizeInt;
begin
  Mask := TopazUICreateImage(Ceil(AViewportWidth), Ceil(AViewportHeight));
  try
    for I := 0 to AMask.ChildNodes.Count - 1 do begin
      Child := AMask.ChildNodes[I];
      if Child.NodeType = ELEMENT_NODE then
        TopazUIDrawSvgNode(TopazUIImageCanvas(Mask)^, ARoot,
          TDOMElement(Child), '#FFFFFFFF', 'none', AFontFamily, AColor,
          0, AOpacity, AViewportWidth, AViewportHeight, AFontSize);
    end;
    TopazUIImageFlush(Mask);
    ACanvas.ClipMask(Mask, TTopazUIRect.Bounds(0, 0,
      AViewportWidth, AViewportHeight));
  finally
    TopazUIFreeImage(Mask);
  end;
end;

procedure TopazUIDrawSvgNode(var ACanvas: TTopazUIElementCanvas;
  ARoot, ANode: TDOMElement; const AFill, AStroke, AFontFamily, AColor: String;
  AStrokeWidth, AOpacity, AViewportWidth, AViewportHeight,
  AFontSize: Double; AVisible: Boolean);
var
  I: SizeInt;
  Child: TDOMNode;
  Target: TDOMElement;
  Name, Fill, Stroke, WidthText, Reference, Transform, Clip, Mask, Filter: String;
  X, Y, W, H, X2, Y2, Radius, Width: Double;
  Opacity, DrawOpacity, FillOpacity, StrokeOpacity, FontSize: Double;
  SymbolW, SymbolH: Double;
  SymbolParts: TStringList;
  Brush: TTopazUIElementShapeBrush;
begin
  Name := LowerCase(String(ANode.TagName));
  if LowerCase(TopazUISvgStyleValue(ANode, 'display', '')) = 'none' then
    exit;
  Reference := TopazUISvgStyleValue(ANode, 'visibility', '');
  if Reference <> '' then
    AVisible := LowerCase(Reference) = 'visible';
  if (Name = 'defs') or (Name = 'lineargradient') or
    (Name = 'radialgradient') or (Name = 'pattern') or
    (Name = 'clippath') or (Name = 'mask') or (Name = 'filter') then
    exit;
  Fill := AFill;
  if ANode.hasAttribute('fill') then
    Fill := String(ANode.getAttribute('fill'));
  Stroke := AStroke;
  if ANode.hasAttribute('stroke') then
    Stroke := String(ANode.getAttribute('stroke'));
  TopazUISvgStyle(ANode, 'fill', Fill);
  TopazUISvgStyle(ANode, 'stroke', Stroke);
  if LowerCase(Fill) = 'currentcolor' then
    Fill := AColor;
  if LowerCase(Stroke) = 'currentcolor' then
    Stroke := AColor;
  if (Fill = '') and (Name <> 'svg') then
    Fill := '#000000';
  if (Fill = '') and (Name = 'svg') then
    Fill := '#000000';
  WidthText := String(ANode.getAttribute('stroke-width'));
  if WidthText = '' then
    WidthText := FloatToStr(AStrokeWidth);
  TopazUISvgStyle(ANode, 'stroke-width', WidthText);
  Opacity := AOpacity * TopazUISvgOpacity(
    TopazUISvgStyleValue(ANode, 'opacity', '1'));
  if AVisible then
    DrawOpacity := Opacity
  else
    DrawOpacity := 0;
  FontSize := TopazUISvgLength(
    TopazUISvgInheritedValue(ANode, 'font-size', FloatToStr(AFontSize)),
    AFontSize, AFontSize);
  if FontSize <= 0 then
    FontSize := AFontSize;
  Width := TopazUISvgLength(WidthText,
    Math.Min(AViewportWidth, AViewportHeight), FontSize);
  if (TopazUISvgUnit > 0) and
    (LowerCase(TopazUISvgStyleValue(ANode, 'vector-effect', '')) = 'non-scaling-stroke') then
    Width := TopazUISvgPen / TopazUISvgUnit;
  FillOpacity := TopazUISvgOpacity(
    TopazUISvgInheritedValue(ANode, 'fill-opacity', '1'));
  StrokeOpacity := TopazUISvgOpacity(
    TopazUISvgInheritedValue(ANode, 'stroke-opacity', '1'));
  Transform := String(ANode.getAttribute('transform'));
  Clip := TopazUISvgStyleValue(ANode, 'clip-path', '');
  Mask := TopazUISvgStyleValue(ANode, 'mask', '');
  Filter := TopazUISvgStyleValue(ANode, 'filter', '');

  ACanvas.Save;
  if DrawOpacity < 1 then
    ACanvas.SetOpacity(DrawOpacity);
  if Transform <> '' then
    TopazUISvgTransform(ACanvas, Transform);
  Reference := TopazUISvgReference(Clip);
  if Reference <> '' then begin
    Target := TopazUISvgFindID(ARoot, Reference);
    if Assigned(Target) then
      TopazUISvgClipNode(ACanvas, ARoot, Target);
  end;
  Reference := TopazUISvgReference(Mask);
  if Reference <> '' then begin
    Target := TopazUISvgFindID(ARoot, Reference);
    if Assigned(Target) then
      TopazUISvgApplyMask(ACanvas, ARoot, Target,
        AViewportWidth, AViewportHeight, Opacity, FontSize,
        AFontFamily, AColor);
  end;
  Reference := TopazUISvgReference(Filter);
  if Reference <> '' then begin
    Target := TopazUISvgFindID(ARoot, Reference);
    if Assigned(Target) then
      TopazUISvgFilter(ACanvas, Target);
  end;

  if (Name = 'use') or (Name = 'symbol') then begin
    Reference := String(ANode.getAttribute('href'));
    if Reference = '' then
      Reference := String(ANode.getAttribute('xlink:href'));
    if (Reference <> '') and (Reference[1] = '#') then begin
      Target := TopazUISvgFindID(ARoot, Copy(Reference, 2, MaxInt));
      if Assigned(Target) then begin
        X := TopazUISvgLength(String(ANode.getAttribute('x')),
          AViewportWidth, FontSize);
        Y := TopazUISvgLength(String(ANode.getAttribute('y')),
          AViewportHeight, FontSize);
        if (X <> 0) or (Y <> 0) then
          ACanvas.Translate(X, Y);
        if LowerCase(String(Target.TagName)) = 'symbol' then begin
          Reference := String(Target.getAttribute('viewBox'));
          if Reference <> '' then begin
            W := TopazUISvgLength(String(ANode.getAttribute('width')), AViewportWidth, FontSize);
            H := TopazUISvgLength(String(ANode.getAttribute('height')), AViewportHeight, FontSize);
            SymbolParts := TStringList.Create;
            try
              SymbolParts.Delimiter := ' ';
              SymbolParts.DelimitedText := StringReplace(Reference, ',', ' ', [rfReplaceAll]);
              if SymbolParts.Count >= 4 then begin
                SymbolW := TopazUISvgNumber(SymbolParts[2], '1');
                SymbolH := TopazUISvgNumber(SymbolParts[3], '1');
                if (W > 0) and (H > 0) then
                  ACanvas.ScaleBy(W / SymbolW, H / SymbolH);
              end;
            finally
              SymbolParts.Free;
            end;
          end;
        end;
        for I := 0 to Target.ChildNodes.Count - 1 do begin
          Child := Target.ChildNodes[I];
          if Child.NodeType = ELEMENT_NODE then
            TopazUIDrawSvgNode(ACanvas, ARoot, TDOMElement(Child),
              Fill, Stroke, TopazUISvgStyleValue(ANode, 'font-family', AFontFamily),
              TopazUISvgStyleValue(ANode, 'color', AColor), Width, Opacity,
              AViewportWidth, AViewportHeight, FontSize, AVisible);
        end;
      end;
    end;
    ACanvas.Restore;
    exit;
  end;

  if Name = 'rect' then begin
    X := TopazUISvgLength(String(ANode.getAttribute('x')),
      AViewportWidth, FontSize);
    Y := TopazUISvgLength(String(ANode.getAttribute('y')),
      AViewportHeight, FontSize);
    W := TopazUISvgLength(String(ANode.getAttribute('width')),
      AViewportWidth, FontSize);
    H := TopazUISvgLength(String(ANode.getAttribute('height')),
      AViewportHeight, FontSize);
    Radius := TopazUISvgLength(String(ANode.getAttribute('rx')),
      Math.Min(AViewportWidth, AViewportHeight), FontSize);
    if TopazUISvgSnapping then begin
      W := TopazUISvgSnap(X + W) - TopazUISvgSnap(X);
      H := TopazUISvgSnap(Y + H) - TopazUISvgSnap(Y);
      X := TopazUISvgSnap(X);
      Y := TopazUISvgSnap(Y);
    end;
    if Fill <> 'none' then begin
      Reference := TopazUISvgReference(Fill);
      Target := TopazUISvgFindID(ARoot, Reference);
      if Assigned(Target) and
        (LowerCase(String(Target.TagName)) = 'pattern') then
        TopazUISvgPatternPaint(ACanvas, ARoot, ANode, Target, Opacity,
          FontSize, Fill, Stroke, AFontFamily, AColor)
      else if TopazUISvgBrush(ARoot, Fill, FillOpacity, Brush) then begin
        if Radius > 0 then
          ACanvas.FillRoundRect(TTopazUIRect.Bounds(X, Y, W, H), Radius, Brush)
        else
          ACanvas.FillRect(TTopazUIRect.Bounds(X, Y, W, H), Brush);
      end;
    end;
    if (Stroke <> '') and (Stroke <> 'none') and (Width > 0) then begin
      TopazUISvgLineStyle(ACanvas, ANode, Width);
      ACanvas.StrokeRect(TTopazUIRect.Bounds(X, Y, W, H),
        TopazUISvgScaleAlpha(TopazUISvgColor(Stroke, ''), StrokeOpacity), Width);
    end;
  end else if (Name = 'circle') or (Name = 'ellipse') then begin
    X := TopazUISvgLength(String(ANode.getAttribute('cx')),
      AViewportWidth, FontSize);
    Y := TopazUISvgLength(String(ANode.getAttribute('cy')),
      AViewportHeight, FontSize);
    if Name = 'circle' then begin
      Radius := TopazUISvgLength(String(ANode.getAttribute('r')),
        Math.Min(AViewportWidth, AViewportHeight), FontSize);
      W := Radius;
      H := Radius;
    end else begin
      W := TopazUISvgLength(String(ANode.getAttribute('rx')),
        AViewportWidth, FontSize);
      H := TopazUISvgLength(String(ANode.getAttribute('ry')),
        AViewportHeight, FontSize);
    end;
    if Fill <> 'none' then begin
      Reference := TopazUISvgReference(Fill);
      Target := TopazUISvgFindID(ARoot, Reference);
      if Assigned(Target) and
        (LowerCase(String(Target.TagName)) = 'pattern') then
        TopazUISvgPatternPaint(ACanvas, ARoot, ANode, Target, Opacity,
          FontSize, Fill, Stroke, AFontFamily, AColor)
      else if TopazUISvgBrush(ARoot, Fill, FillOpacity, Brush) then
        ACanvas.FillEllipse(TTopazUIRect.Bounds(X - W, Y - H, W * 2, H * 2), Brush);
    end;
    if (Stroke <> '') and (Stroke <> 'none') and (Width > 0) then begin
      TopazUISvgLineStyle(ACanvas, ANode, Width);
      ACanvas.StrokeEllipse(TTopazUIRect.Bounds(X - W, Y - H, W * 2, H * 2),
        TopazUISvgScaleAlpha(TopazUISvgColor(Stroke, ''), StrokeOpacity), Width);
    end;
  end else if Name = 'line' then begin
    X := TopazUISvgLength(String(ANode.getAttribute('x1')),
      AViewportWidth, FontSize);
    Y := TopazUISvgLength(String(ANode.getAttribute('y1')),
      AViewportHeight, FontSize);
    X2 := TopazUISvgLength(String(ANode.getAttribute('x2')),
      AViewportWidth, FontSize);
    Y2 := TopazUISvgLength(String(ANode.getAttribute('y2')),
      AViewportHeight, FontSize);
    if (Stroke <> '') and (Stroke <> 'none') then begin
      TopazUISvgLineStyle(ACanvas, ANode, Width);
      ACanvas.DrawLine(X, Y, X2, Y2,
        TopazUISvgScaleAlpha(TopazUISvgColor(Stroke, '#000000'), StrokeOpacity), Width);
    end;
  end else if (Name = 'path') or (Name = 'polyline') or (Name = 'polygon') then begin
    if Name = 'path' then
      TopazUISvgPath(ACanvas, String(ANode.getAttribute('d')))
    else
      TopazUISvgPoints(ACanvas, String(ANode.getAttribute('points')), Name = 'polygon');
    if Fill <> 'none' then begin
      Reference := TopazUISvgReference(Fill);
      Target := TopazUISvgFindID(ARoot, Reference);
      if Assigned(Target) and
        (LowerCase(String(Target.TagName)) = 'pattern') then
        TopazUISvgPatternPaint(ACanvas, ARoot, ANode, Target, Opacity,
          FontSize, Fill, Stroke, AFontFamily, AColor)
      else if TopazUISvgBrush(ARoot, Fill, FillOpacity, Brush) then
        ACanvas.FillPath(Brush);
    end;
    if (Stroke <> '') and (Stroke <> 'none') and (Width > 0) then begin
      TopazUISvgLineStyle(ACanvas, ANode, Width);
      ACanvas.StrokePath(TopazUISvgScaleAlpha(
        TopazUISvgColor(Stroke, '#000000'), StrokeOpacity), Width);
    end;
  end else if (Name = 'text') or (Name = 'tspan') then begin
    if (Name = 'tspan') or (ANode.FirstChild = nil) or
      (ANode.FirstChild.NodeType = TEXT_NODE) then
      TopazUISvgText(ACanvas, ANode,
        '#' + HexStr(TopazUISvgScaleAlpha(TopazUISvgColor(Fill, '#000000'),
        FillOpacity), 8), TopazUISvgStyleValue(ANode, 'font-family', AFontFamily),
        FontSize);
  end;

  for I := 0 to ANode.ChildNodes.Count - 1 do begin
    Child := ANode.ChildNodes[I];
    if Child.NodeType = ELEMENT_NODE then
      TopazUIDrawSvgNode(ACanvas, ARoot, TDOMElement(Child),
        Fill, Stroke, TopazUISvgStyleValue(ANode, 'font-family', AFontFamily),
        TopazUISvgStyleValue(ANode, 'color', AColor), Width, Opacity,
        AViewportWidth, AViewportHeight, FontSize, AVisible);
  end;
  ACanvas.ClearShadow;
  ACanvas.Restore;
end;

procedure TopazUISvgMeasure(ARoot: TDOMElement; out W, H, ViewX, ViewY, ViewW,
  ViewH, RootFontSize: Double);
var
  Root: TDOMElement;
  ViewBox: String;
  Parts: TStringList;
begin
  Root := ARoot;
  if not Assigned(Root) or (LowerCase(String(Root.TagName)) <> 'svg') then
    raise EReadError.Create(TopazMessage(tmTheSVGDocumentHasNoRootSvg));

  RootFontSize := TopazUISvgLength(
    TopazUISvgInheritedValue(Root, 'font-size', '12'), 12, 12);
  W := TopazUISvgLength(String(Root.getAttribute('width')), 0, RootFontSize);
  H := TopazUISvgLength(String(Root.getAttribute('height')), 0, RootFontSize);
  ViewBox := String(Root.getAttribute('viewBox'));
  ViewX := 0;
  ViewY := 0;
  ViewW := W;
  ViewH := H;

  if ViewBox <> '' then begin
    Parts := TStringList.Create;
    try
      Parts.Delimiter := ' ';
      Parts.DelimitedText := StringReplace(ViewBox, ',', ' ', [rfReplaceAll]);

      if Parts.Count >= 4 then begin
        ViewX := TopazUISvgNumber(Parts[0], '0');
        ViewY := TopazUISvgNumber(Parts[1], '0');
        ViewW := TopazUISvgNumber(Parts[2], '0');
        ViewH := TopazUISvgNumber(Parts[3], '0');
        if W <= 0 then
          W := ViewW;
        if H <= 0 then
          H := ViewH;
      end;
    finally
      Parts.Free;
    end;
  end;

  if (W <= 0) or (H <= 0) then
    raise EReadError.Create(TopazMessage(tmTheSVGDocumentMustProvideWidthAnd));

end;

procedure TopazUIPaintSvg(var ACanvas: TTopazUIElementCanvas; ARoot: TDOMElement;
  AOpacity: Double);
var
  W, H, ViewX, ViewY, ViewW, ViewH, RootFontSize: Double;
begin
  TopazUISvgMeasure(ARoot, W, H, ViewX, ViewY, ViewW, ViewH, RootFontSize);
  TopazUISvgUnit := TopazUISvgOuterScale;
  if (ViewW > 0) and (ViewH > 0) then begin
    ACanvas.ScaleBy(W / ViewW, H / ViewH);
    ACanvas.Translate(-ViewX, -ViewY);
    TopazUISvgUnit := TopazUISvgOuterScale * W / ViewW;
  end;
  TopazUIDrawSvgNode(ACanvas, ARoot, ARoot,
    String(ARoot.getAttribute('fill')), String(ARoot.getAttribute('stroke')),
    TopazUISvgStyleValue(ARoot, 'font-family', 'default'),
    TopazUISvgInheritedValue(ARoot, 'color', '#000000'), 1, AOpacity, W, H,
    RootFontSize);
end;

function TopazUILoadSvg(const AFileName: UnicodeString): Pointer;
var
  Document: TXMLDocument;
  W, H, ViewX, ViewY, ViewW, ViewH, RootFontSize: Double;
begin
  Document := nil;
  try
    ReadXMLFile(Document, String(AFileName));
    TopazUISvgMeasure(Document.DocumentElement, W, H, ViewX, ViewY, ViewW, ViewH,
      RootFontSize);

    Result := TopazUICreateImage(Ceil(W), Ceil(H));
    try
      TopazUIImageCanvas(Result)^.Save;
      TopazUIPaintSvg(TopazUIImageCanvas(Result)^, Document.DocumentElement, 1);
      TopazUIImageCanvas(Result)^.Restore;
    except
      TopazUIFreeImage(Result);
      Result := nil;
      raise;
    end;
  finally
    Document.Free;
  end;
end;

var
  FirstFactoryElement: PTopazUIElement;
  AbandonedElements: array of PTopazUIElement;
  AbandonedCount: SizeInt = 0;

{ TTopazUIGraphic }

constructor TTopazUIGraphic.Create;
begin
  inherited Create;
  FReferences := 1;
end;

constructor TTopazUIGraphic.Create(const AFileName: UnicodeString);
begin
  Create;
  LoadFromFile(AFileName);
end;

constructor TTopazUIGraphic.Create(AWidth, AHeight: Integer);
begin
  Create;
  FHandle := TopazUICreateImage(AWidth, AHeight);
end;

function TopazUIUpdateVideoImage(var AHandle: Pointer; APlayer: TTopazMediaPlayer): Boolean; forward;

function TopazUIVideoFrame(AGraphic: TTopazUIGraphic; APlayer: TTopazMediaPlayer): Boolean;
var
  Handle: Pointer;
begin
  Handle := AGraphic.Handle;
  Result := TopazUIUpdateVideoImage(Handle, APlayer);
  if Handle <> AGraphic.Handle then
    AGraphic.ReplaceHandle(Handle);
end;

procedure TTopazUIGraphic.ClearRasters;
var
  I: Integer;
begin
  for I := 0 to High(FRasters) do
    TopazUIFreeImage(FRasters[I].Handle);
  FRasters := nil;
  FRasterNext := 0;
end;

function TTopazUIGraphic.Raster(AWidth, AHeight, APen: Integer; AGray: Boolean): Pointer;
const
  Kept = 6;
var
  I: Integer;
  Root: TDOMElement;
  Canvas: PTopazUIElementCanvas;
  W, H, ViewX, ViewY, ViewW, ViewH, RootFontSize: Double;
begin
  for I := 0 to High(FRasters) do
    if (FRasters[I].Width = AWidth) and (FRasters[I].Height = AHeight) and
      (FRasters[I].Gray = AGray) then
      exit(FRasters[I].Handle);

  Root := TXMLDocument(FVector).DocumentElement;
  TopazUISvgMeasure(Root, W, H, ViewX, ViewY, ViewW, ViewH, RootFontSize);
  Result := TopazUICreateImage(AWidth, AHeight);
  Canvas := TopazUIImageCanvas(Result);
  Canvas^.Save;
  TopazUISvgGray := AGray;
  try
    Canvas^.ScaleBy(AWidth / W, AHeight / H);
    TopazUISvgOuterScale := AWidth / W;
    TopazUISvgPen := APen;
    TopazUISvgSnapping := Root.getAttribute('data-pixel-snap') = 'true';
    TopazUIPaintSvg(Canvas^, Root, 1);
  finally
    TopazUISvgSnapping := False;
    TopazUISvgPen := 1;
    TopazUISvgOuterScale := 1;
    TopazUISvgGray := False;
    Canvas^.Restore;
  end;
  {$ifdef WINDOWS}
  TopazUIImageSeal(Result);
  {$endif}

  if Length(FRasters) < Kept then begin
    I := Length(FRasters);
    SetLength(FRasters, I + 1);
  end else begin
    I := FRasterNext;
    FRasterNext := (I + 1) mod Kept;
    TopazUIFreeImage(FRasters[I].Handle);
  end;
  FRasters[I].Handle := Result;
  FRasters[I].Width := AWidth;
  FRasters[I].Height := AHeight;
  FRasters[I].Gray := AGray;
end;

destructor TTopazUIGraphic.Destroy;
begin
  ClearRasters;
  TopazUIFreeImage(FHandle);
  FVector.Free;

  inherited Destroy;
end;

procedure TTopazUIGraphic.AddReference;
begin
  InterlockedIncrement(FReferences);
end;

procedure TTopazUIGraphic.ReplaceHandle(AHandle: Pointer);
begin
  if FHandle = AHandle then
    exit;
  TopazUIFreeImage(FHandle);
  ClearRasters;
  FreeAndNil(FVector);
  FHandle := AHandle;
end;

procedure TTopazUIGraphic.LoadFromFile(const AFileName: UnicodeString);
var
  Document: TXMLDocument;
begin
  ReplaceHandle(TopazUILoadImage(AFileName));
  FFileName := ExpandFileName(AFileName);

  if LowerCase(ExtractFileExt(String(AFileName))) = '.svg' then begin
    ClearRasters;
    FreeAndNil(FVector);
    ReadXMLFile(Document, String(AFileName));
    FVector := Document;
  end;
end;

procedure TTopazUIGraphic.LoadFromText(const AText: UnicodeString);
var
  TempName: UnicodeString;
  S: UnicodeString;
  B: UTF8String;
  Stream: TFileStream;
begin
  S := Trim(AText);

  if Pos('<SVG', UpperCase(Copy(S, 1, 256))) <> 0 then begin
    TempName := UnicodeString(GetTempFileName('', 'topaz-svg'));
    DeleteFile(String(TempName));
    TempName += '.svg';
    try
      Stream := TFileStream.Create(TempName, fmCreate);
      try
        B := UTF8Encode(S);
        if B <> '' then
          Stream.WriteBuffer(B[1], Length(B));
      finally
        Stream.Free;
      end;

      LoadFromFile(TempName);
      FFileName := '';
    finally
      DeleteFile(String(TempName));
    end;
  end else
    LoadFromBase64(S);
end;

procedure TTopazUIGraphic.LoadFromBase64(const AText: UnicodeString);
var
  S: UnicodeString;
  P: SizeInt;
  B: RawByteString;
  Bytes: TBytes;
begin
  S := Trim(AText);
  P := Pos(',', S);
  if (Length(S) >= 5) and (UpperCase(Copy(S, 1, 5)) = 'DATA:') and (P > 0) then
    Delete(S, 1, P);
  B := DecodeStringBase64(UTF8Encode(S));
  SetLength(Bytes, Length(B));
  if Length(Bytes) > 0 then
    Move(B[1], Bytes[0], Length(Bytes));
  LoadFromBytes(Bytes);
end;

procedure TTopazUIGraphic.LoadFromBytes(const ABytes: TBytes);
var
  TempName: UnicodeString;
  Stream: TFileStream;
begin
  if (Length(ABytes) >= 4) and (ABytes[0] = Ord('<')) and
    (ABytes[1] = Ord('s')) and (ABytes[2] = Ord('v')) and
    (ABytes[3] = Ord('g')) then begin
    TempName := UnicodeString(GetTempFileName('', 'topaz-svg'));
    DeleteFile(String(TempName));
    TempName += '.svg';
    try
      Stream := TFileStream.Create(TempName, fmCreate);
      try
        Stream.WriteBuffer(ABytes[0], Length(ABytes));
      finally
        Stream.Free;
      end;

      LoadFromFile(TempName);
      FFileName := '';
      exit;
    finally
      DeleteFile(String(TempName));
    end;
  end;

  ReplaceHandle(TopazUILoadImageBytes(ABytes));
  FFileName := '';
end;

procedure TTopazUIGraphic.SaveToFile(const AFileName: UnicodeString);
begin
  if FHandle = nil then
    raise EInvalidOperation.Create(TopazMessage(tmGraphicIsNotLoaded));

  TopazUIImageFlush(FHandle);
  TopazUISaveImage(FHandle, AFileName);
  FFileName := ExpandFileName(AFileName);
end;

function TTopazUIGraphic.SaveToBytes(const AExtension: UnicodeString): TBytes;
var
  TempName: UnicodeString;
  Stream: TFileStream;
begin
  TempName := UnicodeString(GetTempFileName('', 'topaz-image'));
  DeleteFile(String(TempName));
  TempName += '.' + AExtension;
  try
    if FHandle = nil then
      raise EInvalidOperation.Create(TopazMessage(tmGraphicIsNotLoaded));

    TopazUIImageFlush(FHandle);
    TopazUISaveImage(FHandle, TempName);
    Stream := TFileStream.Create(TempName, fmOpenRead or fmShareDenyWrite);
    try
      SetLength(Result, Stream.Size);
      if Length(Result) > 0 then
        Stream.ReadBuffer(Result[0], Length(Result));
    finally
      Stream.Free;
    end;
  finally
    DeleteFile(String(TempName));
  end;
end;

procedure TTopazUIGraphic.ReleaseReference;
begin
  if InterlockedDecrement(FReferences) = 0 then
    Free;
end;

function TTopazUIGraphic.GetCanvas: PTopazUIElementCanvas;
begin
  if FHandle = nil then
    raise EInvalidOperation.Create(TopazMessage(tmGraphicIsNotLoaded));

  ClearRasters;
  FreeAndNil(FVector);
  Result := TopazUIImageCanvas(FHandle);
end;

procedure TTopazUIGraphic.DrawOn(ACanvas: PTopazUIElementCanvas; const ARect: TTopazUIRect;
  AOpacity: Double; AGray: Boolean);
var
  Root: TDOMElement;
  W, H, ViewX, ViewY, ViewW, ViewH, RootFontSize, Ratio: Double;
  PixelsWide, PixelsHigh: Integer;
begin
  if not Assigned(FVector) then begin
    ACanvas^.DrawImage(FHandle, ARect, AOpacity);
    exit;
  end;

  if (ARect.Width <= 0) or (ARect.Height <= 0) then
    exit;

  Ratio := ACanvas^.PixelRatio;
  PixelsWide := Round(ARect.Width * Ratio);
  PixelsHigh := Round(ARect.Height * Ratio);
  if (PixelsWide > 0) and (PixelsHigh > 0) and (PixelsWide <= 256) and (PixelsHigh <= 256) then begin
    ACanvas^.DrawImage(Raster(PixelsWide, PixelsHigh, Math.Max(1, Trunc(Ratio + 0.25)), AGray),
      TTopazUIRect.Bounds(Round(ARect.Left * Ratio) / Ratio, Round(ARect.Top * Ratio) / Ratio,
      PixelsWide / Ratio, PixelsHigh / Ratio), AOpacity);
    exit;
  end;

  Root := TXMLDocument(FVector).DocumentElement;
  TopazUISvgMeasure(Root, W, H, ViewX, ViewY, ViewW, ViewH, RootFontSize);
  ACanvas^.Save;
  TopazUISvgGray := AGray;
  try
    ACanvas^.ClipRect(ARect);
    ACanvas^.Translate(ARect.Left, ARect.Top);
    ACanvas^.ScaleBy(ARect.Width / W, ARect.Height / H);
    TopazUISvgOuterScale := ARect.Width / W;
    TopazUIPaintSvg(ACanvas^, Root, AOpacity);
  finally
    TopazUISvgOuterScale := 1;
    TopazUISvgGray := False;
    ACanvas^.Restore;
  end;
end;

{ TTopazUIWindow }

procedure TTopazUIWindow.SetIcon(const APath: UnicodeString);
var
  Image: TTopazUIGraphic;
begin
  Image := nil;

  if APath <> '' then
    Image := TTopazUIGraphic.Create(APath);

  try
    SetIconImage(Image);
  finally
    if Image <> nil then
      Image.ReleaseReference;
  end;
end;

{ TTopazUIControlModel }

constructor TTopazUIControlModel.Create;
begin
  inherited Create;

  NextID := 1;
  Revision := 1;
end;

destructor TTopazUIControlModel.Destroy;
begin
  Clear;
  inherited Destroy;
end;

procedure TTopazUIControlModel.Clear;
var
  I: SizeInt;
begin
  for I := 0 to High(Rows) do
    if Rows[I].Image <> nil then
      Rows[I].Image.ReleaseReference;
  for I := 0 to High(Nodes) do
    if Nodes[I].Image <> nil then
      Nodes[I].Image.ReleaseReference;

  Rows := nil;
  Nodes := nil;
  Columns := nil;
  Groups := nil;
  Changed;
end;

function TTopazUIControlModel.AllocateID: Int64;
begin
  if NextID = High(Int64) then
    raise EInvalidOperation.Create(TopazMessage(tmControlItemIDsAreExhausted));
  Result := NextID;
  Inc(NextID);
  Changed;
end;

procedure TTopazUIControlModel.Changed;
begin
  Inc(Revision);
end;

function TopazUIFilterText(AElement: PTopazUIElement; const AText: UnicodeString): UnicodeString;
var
  I: SizeInt;
  C: UnicodeChar;
  HasSeparator: Boolean;
begin
  Result := AText;
  with AElement^.Properties.Options do begin
    if not Active then
      exit;
    if DigitsOnly then begin
      Result := '';
      HasSeparator := False;
      for I := 1 to Length(AText) do begin
        C := AText[I];
        if (C >= '0') and (C <= '9') then
          Result := Result + C
        else if (C = '-') and (Result = '') then
          Result := Result + C
        else if ((C = '.') or (C = ',')) and not HasSeparator then begin
          Result := Result + C;
          HasSeparator := True;
        end;
      end;
    end;
    if CharCase = 'upper' then
      Result := UnicodeUpperCase(Result)
    else if CharCase = 'lower' then
      Result := UnicodeLowerCase(Result);
    if (MaxLength > 0) and (Length(Result) > MaxLength) then begin
      SetLength(Result, MaxLength);
      if (Ord(Result[MaxLength]) >= $D800) and (Ord(Result[MaxLength]) <= $DBFF) then
        SetLength(Result, MaxLength - 1);
    end;
  end;
end;

function TopazUISliderFlip(AElement: PTopazUIElement; AValue: Double; AFlip: Boolean): Double;
begin
  if AFlip then
    Result := AElement^.Properties.Min + AElement^.Properties.Max - AValue
  else
    Result := AValue;
end;

function TopazUISliderSnap(AElement: PTopazUIElement; AValue: Double): Double;
var
  Part: Double;
begin
  Result := AValue;
  with AElement^.Properties do
    if Options.Active and Options.SnapToTicks and (Options.TickCount >= 2) and (Max > Min) then begin
      Part := (Max - Min) / (Options.TickCount - 1);
      Result := Min + Round((AValue - Min) / Part) * Part;
    end;
end;

procedure NativeCreate(AElement: PTopazUIElement); forward;
procedure NativeDestroy(AElement: PTopazUIElement); forward;
procedure NativeUpdate(AElement: PTopazUIElement); forward;
procedure NativeFocus(AElement: PTopazUIElement); forward;
procedure InvalidateWindowRect(AWindow: PTopazUIWindow; const ARect: TTopazUIRect); forward;
function WindowClientRect(AWindow: PTopazUIWindow): TTopazUIRect; forward;
procedure PlatformElementsChanged(AWindow: PTopazUIWindow); forward;
{$ifdef Windows}
procedure Win32SyncNativeLayout(AWindow: PTopazUIWindow; AScrollOnly: Boolean = False;
  AGeometryOnly: Boolean = False); forward;
procedure Win32QueueScroll(AWindow: PTopazUIWindow;
  AElement: PTopazUIElement = nil); forward;
procedure Win32AnimateScroll(AElement: PTopazUIElement; ADeltaX, ADeltaY: Double); forward;
procedure Win32PrepareTabLayout(AWindow: PTopazUIWindow); forward;
procedure Win32FreeScrollbarOverlay(AElement: PTopazUIElement); forward;
{$endif}
procedure PlatformAnimateScrollbar(AElement: PTopazUIElement); forward;
{$if defined(UNIX) and not defined(DARWIN)}
procedure GtkForgetScrollElement(AElement: PTopazUIElement); forward;
{$endif}

const
  TOPAZ_EVENT_NAMES: array[TTopazUIEventType] of UnicodeString = (
    'create', 'destroy', 'paint', 'hittest', 'closequery', 'dpichanged',
    'resized', 'resizing', 'moved', 'moving',
    'mouseenter', 'mouseleave', 'mousemove', 'mousedown', 'mouseup', 'click',
    'touch', 'gesture',
    'dblclick', 'wheel', 'keydown', 'keyup', 'char', 'focus', 'blur', 'change',
    'input', 'select', 'scroll', 'contextmenu', 'show', 'hide', 'beforepaint',
    'afterpaint', 'nativemessage', 'drawitem', 'error', 'animationframe',
    'animationend',
    'dragstart', 'dragenter', 'dragover', 'dragleave', 'drop', 'dragend',
    'loaded', 'play', 'pause', 'timeupdate', 'ended'
  );

  LISTBOX_ROW_HEIGHT = 22;
  TABVIEW_HEADER_HEIGHT = 32;
  TOPAZ_COLOR_ACCENT = $0078D4FF;
  TOPAZ_COLOR_BORDER = $C8C8C8FF;
  TOPAZ_COLOR_TEXT = $000000FF;

function TopazUIEventName(AType: TTopazUIEventType): UnicodeString;
begin
  Result := TOPAZ_EVENT_NAMES[AType];
end;

function TopazUIEventTypeByName(const AName: UnicodeString;
  out AType: TTopazUIEventType): Boolean;
var
  T: TTopazUIEventType;
  Key: UnicodeString;
begin
  Key := LowerCase(AName);

  for T := Low(TTopazUIEventType) to High(TTopazUIEventType) do
    if TOPAZ_EVENT_NAMES[T] = Key then begin
      AType := T;
      exit(True);
    end;

  Result := False;
end;

{ TTopazUIEventHandlers }

function TTopazUIEventHandlers.IndexOf(const AName: UnicodeString): SizeInt;
var
  i: SizeInt;
  Key: UnicodeString;
begin
  Key := LowerCase(AName);

  for i := 0 to High(Items) do
    if Items[i].Name = Key then
      exit(i);

  Result := -1;
end;

function TTopazUIEventHandlers.Has(const AName: UnicodeString): Boolean;
begin
  Result := IndexOf(AName) >= 0;
end;

procedure TTopazUIEventHandlers.SetHandler(const AName: UnicodeString;
  AProc: TTopazUIHandlerProc; AUserData: Pointer;
  ARelease: TTopazUIHandlerReleaseProc);
var
  Idx: SizeInt;
begin
  if not Assigned(AProc) then begin
    Remove(AName);
    exit;
  end;

  Idx := IndexOf(AName);

  if Idx < 0 then begin
    Idx := Length(Items);
    SetLength(Items, Idx + 1);
  end else if Assigned(Items[Idx].Release) then
    Items[Idx].Release(Items[Idx].UserData);

  Items[Idx].Name := LowerCase(AName);
  Items[Idx].Proc := AProc;
  Items[Idx].UserData := AUserData;
  Items[Idx].Release := ARelease;
end;

function TTopazUIEventHandlers.Remove(const AName: UnicodeString): Boolean;
var
  Idx: SizeInt;
begin
  Idx := IndexOf(AName);
  Result := Idx >= 0;

  if not Result then
    exit;

  if Assigned(Items[Idx].Release) then
    Items[Idx].Release(Items[Idx].UserData);

  Delete(Items, Idx, 1);
end;

procedure TTopazUIEventHandlers.Clear;
var
  i: SizeInt;
  Old: array of TTopazUIEventHandler;
begin
  Old := Items;
  Items := nil;

  for i := 0 to High(Old) do
    if Assigned(Old[i].Release) then
      Old[i].Release(Old[i].UserData);
end;

function TTopazUIEventHandlers.Fire(const AName: UnicodeString;
  AEvent: PTopazUIEvent): Boolean;
var
  Idx: SizeInt;
  H: TTopazUIEventHandler;
begin
  Idx := IndexOf(AName);

  if Idx < 0 then
    exit(False);

  H := Items[Idx];
  Result := H.Proc(AEvent, H.UserData);
end;

{ TTopazUILength }

class function TTopazUILength.Auto: TTopazUILength;
begin
  Result.Kind := lkAuto;
  Result.Value := 0;
end;

class function TTopazUILength.Px(AValue: Double): TTopazUILength;
begin
  Result.Kind := lkPx;
  Result.Value := AValue;
end;

class function TTopazUILength.Percent(AValue: Double): TTopazUILength;
begin
  Result.Kind := lkPercent;
  Result.Value := AValue;
end;

class function TTopazUILength.Fr(AValue: Double): TTopazUILength;
begin
  Result.Kind := lkFr;
  Result.Value := AValue;
end;

{ TTopazUIElementStyle }

{ TTopazUIScrollbarAnimation }

procedure TTopazUIScrollbarAnimation.Reveal;
begin
  VisibleUntil := GetTickCount64 + 1000;
end;

function TTopazUIScrollbarAnimation.Advance(AHovered, APressed,
  ANoAnimations: Boolean): Boolean;
var
  Now: QWord;
  Step, TargetOpacity, TargetExpansion, OldOpacity, OldExpansion: Double;

  function Approach(AValue, ATarget, AStep: Double): Double;
  begin
    if AValue < ATarget then
      Result := Math.Min(ATarget, AValue + AStep)
    else
      Result := Math.Max(ATarget, AValue - AStep);
  end;

begin
  Now := GetTickCount64;

  if AHovered or APressed then
    Reveal;

  TargetOpacity := Ord(Now < VisibleUntil);
  TargetExpansion := Ord(AHovered or APressed);
  OldOpacity := Opacity;
  OldExpansion := Expansion;

  if LastTick = 0 then
    Step := 16
  else
    Step := Math.Min(50, Now - LastTick);

  LastTick := Now;

  if ANoAnimations then begin
    Opacity := TargetOpacity;
    Expansion := TargetExpansion;
  end else begin
    Opacity := Approach(Opacity, TargetOpacity, Step / 200);
    Expansion := Approach(Expansion, TargetExpansion, Step / 120);
  end;

  Result := (Opacity <> OldOpacity) or (Expansion <> OldExpansion) or
    (Opacity > 0) or (Now < VisibleUntil);
end;

{ TTopazUIScrollbarStyle }

procedure TTopazUIScrollbarStyle.Init;
begin
  Width := swAuto;
  Pixels := 12;
  AutoColor := True;
  ThumbColor := $8A8A8AFF;
  TrackColor := $F3F3F3F5;
end;

function TTopazUIScrollbarStyle.Thickness: Double;
begin
  case Width of
    swAuto: Result := 12;
    swThin: Result := 6;
    swNone: Result := 0;
  else
    Result := Pixels;
  end;
end;

{ TTopazUIElementStyle }

procedure TTopazUIElementStyle.Init;
begin
  Display := udBlock;
  Position := upStatic;
  Width := TTopazUILength.Auto;
  Height := TTopazUILength.Auto;
  MinWidth := TTopazUILength.Auto;
  MinHeight := TTopazUILength.Auto;
  MaxWidth := TTopazUILength.Auto;
  MaxHeight := TTopazUILength.Auto;
  Left := TTopazUILength.Auto;
  Top := TTopazUILength.Auto;
  Right := TTopazUILength.Auto;
  Bottom := TTopazUILength.Auto;
  BorderBox := True;
  FlexDirection := fdRow;
  FlexWrap := fwNoWrap;
  JustifyContent := jcStart;
  AlignItems := alStretch;
  AlignSelf := alAuto;
  FlexGrow := 0;
  FlexShrink := 1;
  FlexBasis := TTopazUILength.Auto;
  ColumnGap := 0;
  RowGap := 0;
  GridColumns := nil;
  GridRows := nil;
  GridColumn := 0;
  GridRow := 0;
  GridColumnSpan := 1;
  GridRowSpan := 1;
  Overflow := ovVisible;
  Scrollbar.Init;
  ZIndex := 0;
  Opacity := 1;
  Shape.Fill.SetSolid(0);
  Shape.BorderColor := TOPAZ_COLOR_BORDER;
  Shape.BorderWidth := 0;
  Shape.Radius := 0;
  ShadowColor := 0;
  ShadowBlur := 0;
  ShadowX := 0;
  ShadowY := 0;
end;

{ TTopazUIElementProperties }

procedure TTopazUIElementProperties.Init;
begin
  Visible := True;
  Enabled := True;
  Focusable := False;
  HitTransparent := False;
  ColorScheme := 0;
  Hovered := False;
  Pressed := False;
  Focused := False;
  CustomPaint := False;
  OwnSurface := False;
  OwnFrame := False;
  OwnRadius := False;
  OwnFontName := '';
  OwnFontSize := 0;
  OwnFontWeight := 0;
  OwnFontItalic := False;
  NativeBorder := True;
  OpaqueInsets := Default(TTopazUIRect);
  NativeHidden := False;
  ReplayOnResize := False;
  Text.Init;
  Draggable := False;
  DragData := '';
  Cursor := '';
  CursorImage := nil;
  CursorHandle := 0;
  CursorHotX := 0;
  CursorHotY := 0;
  Container := False;
  Control := ckContainer;
  Kind := ekContainer;
  Style.Init;
  Checked := False;
  Value := 0;
  Min := 0;
  Max := 100;
  Items := nil;
  SelectedIndex := -1;
  Placeholder := '';
  Options := Default(TTopazUINativeOptions);
  Options.Decimals := -1;
  Multiline := False;
  Password := False;
  Group := '';
  ScrollX := 0;
  ScrollY := 0;
  ScrollBars := True;
  ScrollStartX := 0;
  ScrollStartY := 0;
  ScrollTargetX := 0;
  ScrollTargetY := 0;
  ScrollStarted := 0;
  ScrollAnimating := False;
  ScrollHoverAxis := 0;
  ScrollDragAxis := 0;
  ScrollDragOffset := 0;
  ScrollAnimation := Default(TTopazUIScrollbarAnimation);
  {$ifdef windows}
  ScrollbarOverlay := nil;
  {$endif}
  FrameRequested := False;
  ContentWidth := 0;
  ContentHeight := 0;
  Image := nil;
  OwnsImage := False;
  Graphic := nil;
  Model := nil;
  Step := 1;
  OwnerDraw := False;
  ContextMenu := nil;
  ActionProc := nil;
  ActionData := nil;
  ActionRelease := nil;
  Other := nil;
end;

procedure TTopazUIElementProperties.Done;
begin
  FreeAndNil(Model);
  if OwnsImage then
    TopazUIFreeImage(Image);
  if Graphic <> nil then
    Graphic.ReleaseReference;
  Graphic := nil;
  Image := nil;
  OwnsImage := False;
  if Assigned(ContextMenu) then
    PTopazUIContextMenu(ContextMenu)^.ReleaseReference;
  ContextMenu := nil;
  {$ifdef Windows}
  if CursorHandle <> 0 then
    DestroyCursor(HCURSOR(CursorHandle));
  {$endif}
  CursorHandle := 0;
  if CursorImage <> nil then
    CursorImage.ReleaseReference;
  CursorImage := nil;
  Cursor := '';
  if Assigned(ActionRelease) then
    ActionRelease(ActionData);
  ActionProc := nil;
  ActionData := nil;
  ActionRelease := nil;
  Items := nil;
  Options := Default(TTopazUINativeOptions);
  Other := nil;
  Style.GridColumns := nil;
  Style.GridRows := nil;
  Text.Parts := nil;
end;

procedure ApplyControlDefaults(AElement: PTopazUIElement; AControl: TTopazUIControlKind);
begin
  with AElement^, Properties do begin
    Control := AControl;
    Container := AControl in [ckContainer, ckScrollView, ckTabView, ckGroupBox, ckToolbar];
    if AControl in [ckListView, ckTreeView, ckStatusBar] then
      Model := TTopazUIControlModel.Create;

    case AControl of
      ckContainer, ckScrollView, ckToolbar:
        Kind := ekContainer;
      ckButton, ckCheckbox, ckRadio, ckTextbox, ckCombobox, ckListBox, ckSlider, ckProgress,
      ckListView, ckTreeView, ckSpinEdit, ckStatusBar:
        Kind := ekNative;
      {$IFDEF Windows}
      ckTabView:
        Kind := ekNative;
      {$ENDIF}
      {$IFDEF DARWIN}
      ckTabView, ckSwitch:
        Kind := ekNative;
      {$ENDIF}
    else
      Kind := ekDrawn;
    end;

    Focusable := AControl in [ckButton, ckCheckbox, ckRadio, ckTextbox,
      ckCombobox, ckListBox, ckSlider, ckSwitch, ckTabView, ckListView, ckTreeView, ckSpinEdit];

    case AControl of
      ckToolbar: begin
        Style.Display := udFlex;
        Style.FlexDirection := fdRow;
        Style.AlignItems := alCenter;
        Style.ColumnGap := 4;
      end;
      ckContainer, ckScrollView:
        Style.Overflow := ovScroll;
      ckListBox: begin
        Style.Shape.Fill.SetSolid($FFFFFFFF);
        Style.Shape.BorderWidth := 1;
        Style.Shape.Radius := 4;
        Style.Overflow := ovHidden;
      end;
      ckTabView: begin
        {$IFDEF Windows}
        Style.Shape.Fill.SetSolid($F9F9F9FF);
        {$ENDIF}
        {$IFDEF DARWIN}
        Base.Box.Padding := CocoaTabPadding;
        {$ELSE}
        Base.Box.Padding.Top := TABVIEW_HEADER_HEIGHT;
        {$ENDIF}
        SelectedIndex := 0;
      end;
      ckGroupBox: begin
        Style.Overflow := ovScroll;
        Base.Box.Padding := TTopazUIBoxPart.Create(12, 22, 12, 12);
        Style.Shape.BorderWidth := 1;
        Style.Shape.Radius := 6;
      end;
      ckSeparator:
        Style.Shape.Fill.SetSolid(TOPAZ_COLOR_BORDER);
      ckProgress: begin
        Min := 0;
        Max := 100;
      end;
    end;
  end;
end;

function ElemText(AElement: PTopazUIElement): UnicodeString;
begin
  with AElement^.Properties.Text do
    if Length(Parts) > 0 then
      Result := Parts[0].Content
    else
      Result := '';
end;

function MakeTextBlock(const AText: UnicodeString; AColor: TTopazUIColor;
  AHorizontal, AVertical: TTopazUIElementTextPosition;
  ASize: Double = 0): TTopazUIElementTextBlock;
var
  T: TTopazUIElementText;
begin
  Result.Init;
  T.Init;
  T.Content := AText;
  T.Color := AColor;
  T.HorizontalPosition := AHorizontal;
  T.VerticalPosition := AVertical;

  if ASize > 0 then
    T.Font.Size := ASize;

  Result.AddText(T);
end;

{ TTopazUIElement }

procedure TTopazUIElement.Init(AControl: TTopazUIControlKind);
begin
  FFactoryOwned := False;
  FFactoryPrevious := nil;
  FFactoryNext := nil;
  FAbandoned := False;
  Owner := nil;
  OwnerGone := nil;
  FMaxContentWidthValid := False;
  FMaxContentWidth := 0;
  FLayoutValid := False;
  FLayoutAutoHeight := False;
  FLayoutWidth := 0;
  FLayoutHeight := 0;
  FSizedWidth := 0;
  FSizedHeight := 0;
  FShot := TTopazUIRect.Empty;
  FResizedAt := 0;
  FSizingInPaint := False;
  Base.Reset;
  Name := '';
  Window := nil;
  Canvas.Context := nil;
  Canvas.Window := nil;
  Canvas.Width := 0;
  Canvas.Height := 0;
  Canvas.Active := False;
  Canvas.HasDirtyRect := False;
  Canvas.Path := nil;
  Children := nil;
  Properties.Init;
  ParentType := eptNone;
  ApplyControlDefaults(@Self, AControl);
end;

procedure TTopazUIElement.Done;
var
  I: SizeInt;
begin
  if Assigned(OwnerGone) then
    OwnerGone(Owner);
  OwnerGone := nil;
  Owner := nil;
  TopazUIStopElementAnimations(@Self);
  {$ifdef windows}
  Win32FreeScrollbarOverlay(@Self);
  {$endif}
  {$if defined(UNIX) and not defined(DARWIN)}
  GtkForgetScrollElement(@Self);
  {$endif}
  if FFactoryOwned then begin
    if Assigned(FFactoryPrevious) then
      FFactoryPrevious^.FFactoryNext := FFactoryNext
    else
      FirstFactoryElement := FFactoryNext;
    if Assigned(FFactoryNext) then
      FFactoryNext^.FFactoryPrevious := FFactoryPrevious;
    FFactoryOwned := False;
    FFactoryPrevious := nil;
    FFactoryNext := nil;
  end;
  Detach;

  for I := Low(Children) to High(Children) do begin
    Children[I]^.Done;
    Dispose(Children[I]);
  end;

  Children := nil;
  Base.Handlers.Clear;
  Properties.Done;
  Canvas.Path := nil;
end;

procedure TTopazUIElement.AddChild(AChild: PTopazUIElement);
var
  I: SizeInt;
begin
  if not Assigned(AChild) or (AChild = @Self) then
    exit;

  for I := Low(Children) to High(Children) do
    if Children[I] = AChild then
      exit;

  AChild^.ParentType := eptElement;
  AChild^.ParentElement := @Self;
  Insert(AChild, Children, Length(Children));

  if Assigned(Window) then begin
    AChild^.Attach(Window);
    Window^.RequestLayout(@Self);
  end;
end;

procedure TTopazUIElement.RemoveChild(AChild: PTopazUIElement; AFree: Boolean);
var
  I: SizeInt;
  Wnd: PTopazUIWindow;
begin
  Wnd := Window;

  for I := Low(Children) to High(Children) do begin
    if Children[I] <> AChild then
      continue;

    AChild^.Detach;
    Delete(Children, I, 1);
    AChild^.ParentType := eptNone;

    if AFree then begin
      AChild^.Done;
      Dispose(AChild);
    end;

    if Assigned(Wnd) then
      Wnd^.RequestLayout(@Self);

    exit;
  end;
end;

procedure TTopazUIElement.SetText(const AText: UnicodeString);
var
  T: TTopazUIElementText;
begin
  if Length(Properties.Text.Parts) = 0 then begin
    T.Init;
    Properties.Text.AddText(T);
  end;

  Properties.Text.Parts[0].Content := AText;

  if Assigned(Window) then begin
    Window^.RequestLayout(@Self);
    UpdateNative;
  end;
end;

function TTopazUIElement.GetText: UnicodeString;
begin
  Result := ElemText(@Self);
end;

function TTopazUIElement.Fire(const AName: UnicodeString;
  AEvent: PTopazUIEvent): Boolean;
begin
  Result := Base.Handlers.Fire(AName, AEvent);
end;

function TTopazUIElement.Dispatch(AEvent: PTopazUIEvent): Boolean;
var
  Cur: PTopazUIElement;
  EvName: UnicodeString;
  Bubbles: Boolean;
begin
  Result := False;
  EvName := TopazUIEventName(AEvent^.&Type);
  Bubbles := AEvent^.&Type in [uieMouseMove, uieMouseDown, uieMouseUp, uieClick,
    uieDblClick, uieMouseWheel, uieKeyDown, uieKeyUp, uieChar, uieContextMenu];

  if not Properties.Enabled and Bubbles then
    exit;

  Cur := @Self;
  AEvent^.Target := @Self;

  while Assigned(Cur) do begin
    if Cur^.Base.Handlers.Fire(EvName, AEvent) then
      exit(True);

    if (Cur = @Self) and Assigned(Properties.ActionProc) and
       Properties.ActionProc(@Self, AEvent, Properties.ActionData) then
      exit(True);

    if Assigned(Cur^.Base.Events) and (Cur = @Self) and Cur^.Base.Events(AEvent) then
      exit(True);

    if not Bubbles then
      exit;

    case Cur^.ParentType of
      eptElement:
        Cur := Cur^.ParentElement;
      eptWindow: begin
        Result := Cur^.ParentWindow^.Base.Handlers.Fire(EvName, AEvent);
        exit;
      end;
    else
      exit;
    end;
  end;
end;

procedure TTopazUIElement.Invalidate;
var
  R: TTopazUIRect;
  Cur: PTopazUIElement;
begin
  if not Assigned(Window) or (Window^.Base.Handle = 0) or FSizingInPaint then
    exit;
  if Window^.ElementUpdateDepth > 0 then
    exit;

  R := AbsoluteBounds;
  InvalidateWindowRect(Window, R.Inflate(2, 2));

  if Properties.Kind = ekNative then
    NativeUpdate(@Self);

  Cur := @Self;

  while Cur^.ParentType = eptElement do begin
    Cur := Cur^.ParentElement;

    if (Cur^.Properties.Control = ckTabView) and (Cur^.Base.Handle <> 0) then
      NativeUpdate(Cur);
  end;
end;

procedure TTopazUIElement.InvalidatePaint;
begin
  if not Assigned(Window) or (Window^.Base.Handle = 0) or
    (Window^.ElementUpdateDepth > 0) then
    exit;
  InvalidateWindowRect(Window, AbsoluteBounds.Inflate(2, 2));
end;

procedure TTopazUIElement.InvalidateArea(AX, AY, AWidth, AHeight: Double);
var
  Origin: TPointF;
  Bounds: TTopazUIRect;
begin
  if (AWidth <= 0) or (AHeight <= 0) then
    raise EInvalidOperation.Create(TopazMessage(tmInvalidElementInvalidationArea));

  if not Assigned(Window) or (Window^.Base.Handle = 0) or
    (Window^.ElementUpdateDepth > 0) or FSizingInPaint then
    exit;
  if Properties.Kind = ekNative then begin
    Invalidate;
    exit;
  end;

  Origin := AbsoluteOrigin;
  Bounds := TTopazUIRect.Bounds(Origin.X + AX, Origin.Y + AY, AWidth, AHeight);
  InvalidateWindowRect(Window, Bounds.Inflate(2, 2));
end;

procedure TTopazUIElement.UpdateNative;
begin
  if Properties.Kind = ekNative then
    NativeUpdate(@Self);

  Invalidate;
end;

procedure TTopazUIElement.Focus;
begin
  if Assigned(Window) then
    Window^.FocusElement(@Self);
end;

procedure TTopazUIElement.Attach(AWindow: PTopazUIWindow);
var
  I: SizeInt;
begin
  Window := AWindow;

  for I := 0 to High(Children) do
    Children[I]^.Attach(AWindow);

  if (Properties.Kind = ekNative) and Assigned(AWindow) and
    AWindow^.Base.Initialized and (Base.Handle = 0) then
      NativeCreate(@Self);
end;

procedure TTopazUIElement.Detach;
var
  I: SizeInt;
begin
  {$ifdef windows}
  Win32FreeScrollbarOverlay(@Self);
  {$endif}
  Properties.ScrollAnimating := False;
  for I := 0 to High(Children) do
    Children[I]^.Detach;

  if Assigned(Window) then begin
    if Window^.FocusedElement = @Self then
      Window^.FocusedElement := nil;
    if Window^.HoverElement = @Self then
      Window^.HoverElement := nil;
    if Window^.PressedElement = @Self then
      Window^.PressedElement := nil;
    if Window^.DragSource = @Self then begin
      Window^.DragSource := nil;
      Window^.DragActive := False;
    end;
    if Window^.DragTarget = @Self then
      Window^.DragTarget := nil;
  end;

  if Base.Handle <> 0 then
    NativeDestroy(@Self);

  Window := nil;
end;

function MarginH(E: PTopazUIElement): Double; inline;
begin
  Result := E^.Base.Box.Margins.Left + E^.Base.Box.Margins.Right;
end;

function MarginV(E: PTopazUIElement): Double; inline;
begin
  Result := E^.Base.Box.Margins.Top + E^.Base.Box.Margins.Bottom;
end;

function InsetH(E: PTopazUIElement): Double; inline;
begin
  Result := E^.Base.Box.Padding.Left + E^.Base.Box.Padding.Right +
    2 * E^.Properties.Style.Shape.BorderWidth;
end;

function GroupCaptionHeight(E: PTopazUIElement): Double;
begin
  Result := 0;
  if (E^.Properties.Control = ckGroupBox) and (ElemText(E) <> '') then
    Result := Math.Max(20, TopazUIMeasureText(E^.Properties.Text, 0).Y);
end;

function ContentPaddingTop(E: PTopazUIElement): Double;
begin
  Result := E^.Base.Box.Padding.Top;
  if (E^.Properties.Control = ckGroupBox) and (ElemText(E) <> '') then
    Result := Math.Max(Result, GroupCaptionHeight(E) + 4);
end;

function InsetV(E: PTopazUIElement): Double; inline;
begin
  Result := ContentPaddingTop(E) + E^.Base.Box.Padding.Bottom +
    2 * E^.Properties.Style.Shape.BorderWidth;
end;

function InsetLeft(E: PTopazUIElement): Double; inline;
begin
  Result := E^.Base.Box.Padding.Left + E^.Properties.Style.Shape.BorderWidth;
end;

function InsetTop(E: PTopazUIElement): Double; inline;
begin
  Result := ContentPaddingTop(E) + E^.Properties.Style.Shape.BorderWidth;
end;

function InFlow(AParent, AChild: PTopazUIElement; AIndex: SizeInt): Boolean;
begin
  Result := AChild^.Properties.Visible and
    (AChild^.Properties.Style.Display <> udNone) and
    (AChild^.Properties.Style.Position <> upAbsolute);

  if Result and (AParent^.Properties.Control = ckTabView) then
    Result := AIndex = AParent^.Properties.SelectedIndex;
end;

function IsLaidOut(AParent, AChild: PTopazUIElement; AIndex: SizeInt): Boolean;
begin
  Result := AChild^.Properties.Visible and
    (AChild^.Properties.Style.Display <> udNone);

  if Result and (AParent^.Properties.Control = ckTabView) then
    Result := AIndex = AParent^.Properties.SelectedIndex;
end;

function SpecSize(E: PTopazUIElement; AHoriz: Boolean; ARef: Double;
  AKnown: Boolean; out V: Double): Boolean;
var
  L: TTopazUILength;
begin
  if AHoriz then
    L := E^.Properties.Style.Width
  else
    L := E^.Properties.Style.Height;

  Result := False;
  V := 0;

  case L.Kind of
    lkPx: begin
      V := L.Value;
      Result := True;
    end;
    lkPercent:
      if AKnown then begin
        V := ARef * L.Value / 100;
        Result := True;
      end;
  end;

  if Result and not E^.Properties.Style.BorderBox then
    if AHoriz then
      V += InsetH(E)
    else
      V += InsetV(E);
end;

procedure ApplyMinMax(E: PTopazUIElement; AHoriz: Boolean; ARef: Double;
  AKnown: Boolean; var V: Double);

  function Resolve(const L: TTopazUILength; out R: Double): Boolean;
  begin
    Result := False;
    R := 0;

    case L.Kind of
      lkPx: begin
        R := L.Value;
        Result := True;
      end;
      lkPercent:
        if AKnown then begin
          R := ARef * L.Value / 100;
          Result := True;
        end;
    end;

    if Result and not E^.Properties.Style.BorderBox then
      if AHoriz then
        R += InsetH(E)
      else
        R += InsetV(E);
  end;

var
  R: Double;
begin
  with E^.Properties.Style do begin
    if AHoriz then begin
      if Resolve(MaxWidth, R) then
        V := Math.Min(V, R);
      if Resolve(MinWidth, R) then
        V := Math.Max(V, R);
    end else begin
      if Resolve(MaxHeight, R) then
        V := Math.Min(V, R);
      if Resolve(MinHeight, R) then
        V := Math.Max(V, R);
    end;
  end;

  if V < 0 then
    V := 0;
end;

function TextSizeOf(E: PTopazUIElement; AMaxW: Double): TPointF;
begin
  if Length(E^.Properties.Text.Parts) = 0 then
    exit(TPointF.Create(0, 0));

  Result := TopazUIMeasureText(E^.Properties.Text, AMaxW);
end;

function LeafSize(E: PTopazUIElement; AMaxW: Double): TPointF;
var
  T: TPointF;
  I: SizeInt;
  W, ItemW: Double;
  InnerMax: Double;
  Img: TPointF;
begin
  InnerMax := 0;
  if AMaxW > 0 then
    InnerMax := Math.Max(1, AMaxW - InsetH(E));

  case E^.Properties.Control of
    ckSwitch, ckSlider, ckProgress, ckTextbox, ckListBox, ckImage, ckSeparator,
    ckListView, ckTreeView, ckSpinEdit, ckStatusBar:
      T := TPointF.Create(0, 0);
  else
    T := TextSizeOf(E, InnerMax);
  end;

  with E^.Properties do
    case Control of
      ckButton:
        Result := TPointF.Create(T.X + 28, Math.Max(T.Y + 10, 28));
      ckCheckbox, ckRadio:
        Result := TPointF.Create(T.X + 26, Math.Max(T.Y, 20));
      ckSwitch:
        Result := TPointF.Create(40, 20);
      ckSlider:
        Result := TPointF.Create(140, 22);
      ckProgress:
        Result := TPointF.Create(140, 10);
      ckTextbox:
        Result := TPointF.Create(140, IfThen(Multiline, 60, 26));
      ckListView, ckTreeView:
        Result := TPointF.Create(240, 160);
      ckSpinEdit:
        Result := TPointF.Create(120, 28);
      ckStatusBar:
        Result := TPointF.Create(240, 24);
      ckCombobox: begin
        W := T.X;
        for I := 0 to High(Items) do begin
          ItemW := TopazUIMeasureText(MakeTextBlock(Items[I], 0, tpStart, tpStart), 0).X;
          if ItemW > W then
            W := ItemW;
        end;
        Result := TPointF.Create(W + 40, 28);
      end;
      ckListBox:
        Result := TPointF.Create(160, Math.Max(60, Length(Items) * LISTBOX_ROW_HEIGHT + 4));
      ckImage: begin
        Img := TPointF.Create(0, 0);
        if Assigned(Image) then
          Img := TopazUIImageSize(Image);
        Result := Img;
      end;
      ckSeparator:
        Result := TPointF.Create(1, 1);
    else
      Result := T;
    end;

  Result.X += InsetH(E);
  Result.Y += InsetV(E);
end;

type

  { TTopazUIGridPlace }

  TTopazUIGridPlace = record
    Col, Row, ColSpan, RowSpan: Integer;
  end;

  TTopazUIGridPlaces = array of TTopazUIGridPlace;

procedure PlaceGrid(E: PTopazUIElement; out APlaces: TTopazUIGridPlaces;
  out ARows, ACols: Integer);
var
  Occ: array of array of Boolean = nil;
  CursorR, CursorC: Integer;
  I: SizeInt;
  P: PTopazUIElement;

  function Free(R, C, RS, CS: Integer): Boolean;
  var
    RR, CC: Integer;
  begin
    for RR := R to R + RS - 1 do
      for CC := C to C + CS - 1 do
        if (RR < Length(Occ)) and Occ[RR][CC] then
          exit(False);

    Result := True;
  end;

  procedure Take(R, C, RS, CS: Integer);
  var
    RR, CC: Integer;
  begin
    while Length(Occ) < R + RS do begin
      SetLength(Occ, Length(Occ) + 1);
      SetLength(Occ[High(Occ)], ACols);
    end;

    for RR := R to R + RS - 1 do
      for CC := C to C + CS - 1 do
        Occ[RR][CC] := True;
  end;

var
  CS, RS, R, C: Integer;
  Found: Boolean;
begin
  ACols := Math.Max(1, Length(E^.Properties.Style.GridColumns));
  SetLength(APlaces, Length(E^.Children));
  CursorR := 0;
  CursorC := 0;

  for I := 0 to High(E^.Children) do begin
    P := E^.Children[I];
    APlaces[I].Col := -1;

    if not InFlow(E, P, I) then
      continue;

    CS := Math.Min(Math.Max(1, P^.Properties.Style.GridColumnSpan), ACols);
    RS := Math.Max(1, P^.Properties.Style.GridRowSpan);

    if (P^.Properties.Style.GridColumn > 0) and (P^.Properties.Style.GridRow > 0) then begin
      C := Math.Min(P^.Properties.Style.GridColumn - 1, ACols - CS);
      R := P^.Properties.Style.GridRow - 1;
      Found := True;
    end else begin
      R := CursorR;
      C := CursorC;
      if P^.Properties.Style.GridColumn > 0 then
        C := Math.Min(P^.Properties.Style.GridColumn - 1, ACols - CS);
      Found := False;

      while not Found do begin
        if (C + CS <= ACols) and Free(R, C, RS, CS) then
          Found := True
        else if P^.Properties.Style.GridColumn > 0 then
          Inc(R)
        else begin
          Inc(C);
          if C + CS > ACols then begin
            C := 0;
            Inc(R);
          end;
        end;
      end;
    end;

    Take(R, C, RS, CS);
    APlaces[I].Col := C;
    APlaces[I].Row := R;
    APlaces[I].ColSpan := CS;
    APlaces[I].RowSpan := RS;
    CursorR := R;
    CursorC := C + CS;
    if CursorC >= ACols then begin
      CursorC := 0;
      Inc(CursorR);
    end;
  end;

  ARows := Math.Max(Length(Occ), Length(E^.Properties.Style.GridRows));
end;

function MaxContentW(E: PTopazUIElement): Double; forward;
procedure LayoutNode(E: PTopazUIElement; BW, BH: Double; AutoH: Boolean); forward;

procedure ClearLayoutMeasurements(E: PTopazUIElement);
var
  I: SizeInt;
begin
  E^.FMaxContentWidthValid := False;
  E^.FLayoutValid := False;
  for I := 0 to High(E^.Children) do
    ClearLayoutMeasurements(E^.Children[I]);
end;

function OuterMaxW(E: PTopazUIElement): Double;
begin
  Result := MaxContentW(E) + MarginH(E);
end;

function MaxContentW(E: PTopazUIElement): Double;
var
  I: SizeInt;
  V, Sum, Cur: Double;
  Places: TTopazUIGridPlaces;
  NRows, NCols, C: Integer;
  ColW: array of Double;
  Gap: Double;
  P: PTopazUIElement;
begin
  if E^.FMaxContentWidthValid then
    exit(E^.FMaxContentWidth);

  if SpecSize(E, True, 0, False, V) then begin
    ApplyMinMax(E, True, 0, False, V);
    E^.FMaxContentWidth := V;
    E^.FMaxContentWidthValid := True;
    exit(V);
  end;

  with E^.Properties do
    if not Container then
      V := LeafSize(E, 0).X
    else begin
      Sum := 0;
      Cur := 0;
      Gap := Style.ColumnGap;

      case Style.Display of
        udFlex:
          for I := 0 to High(E^.Children) do begin
            P := E^.Children[I];
            if not InFlow(E, P, I) then
              continue;
            if Style.FlexDirection in [fdRow, fdRowReverse] then begin
              if Sum > 0 then
                Sum += Gap;
              Sum += OuterMaxW(P);
            end else
              Sum := Math.Max(Sum, OuterMaxW(P));
          end;
        udGrid: begin
          PlaceGrid(E, Places, NRows, NCols);
          SetLength(ColW, NCols);
          for C := 0 to NCols - 1 do
            if (C <= High(Style.GridColumns)) and (Style.GridColumns[C].Kind = lkPx) then
              ColW[C] := Style.GridColumns[C].Value
            else
              ColW[C] := 0;

          for I := 0 to High(E^.Children) do
            if (Places[I].Col >= 0) and (Places[I].ColSpan = 1) then begin
              C := Places[I].Col;
              if not ((C <= High(Style.GridColumns)) and (Style.GridColumns[C].Kind = lkPx)) then
                ColW[C] := Math.Max(ColW[C], OuterMaxW(E^.Children[I]));
            end;

          for C := 0 to NCols - 1 do
            Sum += ColW[C];
          Sum += Gap * (NCols - 1);
        end;
      else
        for I := 0 to High(E^.Children) do
          if InFlow(E, E^.Children[I], I) then
            Sum := Math.Max(Sum, OuterMaxW(E^.Children[I]));
      end;

      if Control = ckTabView then
        Sum := Math.Max(Sum, 0);

      V := Sum + InsetH(E);
    end;

  ApplyMinMax(E, True, 0, False, V);
  E^.FMaxContentWidth := V;
  E^.FMaxContentWidthValid := True;
  Result := V;
end;

procedure LayoutAbsolute(E: PTopazUIElement; CW, CH: Double);
var
  I: SizeInt;
  P: PTopazUIElement;
  W, H, X, Y: Double;
  HasW, HasH: Boolean;
  BaseX, BaseY: Double;
begin
  BaseX := E^.Properties.Style.Shape.BorderWidth;
  BaseY := BaseX;

  for I := 0 to High(E^.Children) do begin
    P := E^.Children[I];

    if not IsLaidOut(E, P, I) or (P^.Properties.Style.Position <> upAbsolute) then
      continue;

    with P^.Properties.Style do begin
      HasW := SpecSize(P, True, CW, True, W);
      HasH := SpecSize(P, False, CH, True, H);

      if not HasW then
        if (Left.Kind = lkPx) and (Right.Kind = lkPx) then
          W := CW - Left.Value - Right.Value - MarginH(P)
        else
          W := MaxContentW(P);

      ApplyMinMax(P, True, CW, True, W);

      if not HasH and (Top.Kind = lkPx) and (Bottom.Kind = lkPx) then begin
        H := CH - Top.Value - Bottom.Value - MarginV(P);
        HasH := True;
      end;

      if HasH then begin
        ApplyMinMax(P, False, CH, True, H);
        LayoutNode(P, W, H, False);
      end else
        LayoutNode(P, W, 0, True);

      H := P^.Base.Box.Height;

      if Left.Kind = lkPx then
        X := Left.Value + P^.Base.Box.Margins.Left
      else if Right.Kind = lkPx then
        X := CW - Right.Value - W - P^.Base.Box.Margins.Right
      else
        X := P^.Base.Box.Margins.Left;

      if Top.Kind = lkPx then
        Y := Top.Value + P^.Base.Box.Margins.Top
      else if Bottom.Kind = lkPx then
        Y := CH - Bottom.Value - H - P^.Base.Box.Margins.Bottom
      else
        Y := P^.Base.Box.Margins.Top;
    end;

    P^.Base.Box.Left := Round(BaseX + X);
    P^.Base.Box.Top := Round(BaseY + Y);
  end;
end;

procedure ApplyRelative(E: PTopazUIElement);
var
  I: SizeInt;
  P: PTopazUIElement;
begin
  for I := 0 to High(E^.Children) do begin
    P := E^.Children[I];

    if P^.Properties.Style.Position <> upRelative then
      continue;

    with P^.Properties.Style do begin
      if Left.Kind = lkPx then
        P^.Base.Box.Left += Round(Left.Value)
      else if Right.Kind = lkPx then
        P^.Base.Box.Left -= Round(Right.Value);

      if Top.Kind = lkPx then
        P^.Base.Box.Top += Round(Top.Value)
      else if Bottom.Kind = lkPx then
        P^.Base.Box.Top -= Round(Bottom.Value);
    end;
  end;
end;

function StretchesInBlock(E: PTopazUIElement): Boolean;
begin
  Result := E^.Properties.Container or
    (E^.Properties.Control in [ckLabel, ckSeparator, ckListBox, ckListView, ckTreeView, ckStatusBar]);
end;

procedure LayoutBlock(E: PTopazUIElement; CW, CH: Double; AutoH: Boolean;
  out AContentW, AContentH: Double);
var
  I: SizeInt;
  P: PTopazUIElement;
  Y, W, H, X: Double;
  HasW, HasH: Boolean;
  Ink: Double;
begin
  Y := 0;
  AContentW := 0;
  Ink := 0;

  for I := 0 to High(E^.Children) do begin
    P := E^.Children[I];

    if not InFlow(E, P, I) then
      continue;

    HasW := SpecSize(P, True, CW, True, W);

    if not HasW then
      if StretchesInBlock(P) then
        W := CW - MarginH(P)
      else
        W := Math.Min(MaxContentW(P), Math.Max(0, CW - MarginH(P)));

    ApplyMinMax(P, True, CW, True, W);
    HasH := SpecSize(P, False, CH, not AutoH, H);

    if HasH then begin
      ApplyMinMax(P, False, CH, not AutoH, H);
      LayoutNode(P, W, H, False);
    end else
      LayoutNode(P, W, 0, True);

    H := P^.Base.Box.Height;
    X := P^.Base.Box.Margins.Left;

    P^.Base.Box.Left := Round(InsetLeft(E) + X);
    P^.Base.Box.Top := Round(InsetTop(E) + Y + P^.Base.Box.Margins.Top);
    Y += H + MarginV(P);
    AContentW := Math.Max(AContentW, X + W + P^.Base.Box.Margins.Right);
  end;

  AContentH := Y;
end;

type

  { TFlexItem }

  TFlexItem = record
    P: PTopazUIElement;
    Main, Cross: Double;
    MarginMain, MarginCross: Double;
    Grow, Shrink: Double;
    Align: TTopazUIAlign;
    PosMain, PosCross: Double;
    Laid: Boolean;
    LW, LH: Double;
    CrossAuto: Boolean;
  end;

procedure LayoutFlex(E: PTopazUIElement; CW, CH: Double; AutoH: Boolean;
  out AContentW, AContentH: Double);
var
  Items: array of TFlexItem = nil;
  IsRow, Rev, MainFinite, CrossKnown, Wrap: Boolean;
  AvailMain, AvailCross, MainGap, CrossGap: Double;
  I, J, LineStart, N: SizeInt;
  P: PTopazUIElement;
  V, Sum, Free, TotalGrow, TotalScaled, Used, Off, GapExtra, LineCross, CrossCursor, CrossReach,
    MaxMain, Cursor, W, H, MC: Double;
  Count: SizeInt;
  HasSpec: Boolean;

  function BasisOf(var It: TFlexItem): Double;
  var
    L: TTopazUILength;
    Spec: Double;
  begin
    L := P^.Properties.Style.FlexBasis;

    if L.Kind = lkPx then
      exit(L.Value);
    if L.Kind = lkPercent then
      if MainFinite then
        exit(AvailMain * L.Value / 100);

    if SpecSize(P, IsRow, AvailMain, MainFinite, Spec) then
      exit(Spec);

    if IsRow then
      Result := MaxContentW(P)
    else begin
      LayoutNode(P, It.Cross, 0, True);
      It.Laid := True;
      It.LW := It.Cross;
      It.LH := P^.Base.Box.Height;
      Result := It.LH;
    end;
  end;

  function OuterMain(const It: TFlexItem): Double; inline;
  begin
    Result := It.Main + It.MarginMain;
  end;

  procedure FinishLine(AFrom, ATo: SizeInt);
  var
    K: SizeInt;
    LineMax: Double;
  begin
    Count := ATo - AFrom + 1;
    Sum := MainGap * (Count - 1);
    TotalGrow := 0;
    TotalScaled := 0;

    for K := AFrom to ATo do begin
      Sum += OuterMain(Items[K]);
      TotalGrow += Items[K].Grow;
      TotalScaled += Items[K].Shrink * Items[K].Main;
    end;

    if MainFinite then begin
      Free := AvailMain - Sum;

      if (Free > 0) and (TotalGrow > 0) then
        for K := AFrom to ATo do
          Items[K].Main += Free * Items[K].Grow / TotalGrow
      else if (Free < 0) and (TotalScaled > 0) then
        for K := AFrom to ATo do
          Items[K].Main += Free * (Items[K].Shrink * Items[K].Main) / TotalScaled;
    end;

    Used := MainGap * (Count - 1);

    for K := AFrom to ATo do begin
      P := Items[K].P;
      if Items[K].Main < 0 then
        Items[K].Main := 0;
      ApplyMinMax(P, IsRow, AvailMain, MainFinite, Items[K].Main);
      Used += OuterMain(Items[K]);

      if IsRow then begin
        if SpecSize(P, False, CH, not AutoH, H) then begin
          ApplyMinMax(P, False, CH, not AutoH, H);
          Items[K].Cross := H;
          Items[K].CrossAuto := False;
        end else begin
          if not (Items[K].Laid and (Items[K].LW = Items[K].Main)) then begin
            LayoutNode(P, Items[K].Main, 0, True);
            Items[K].Laid := True;
            Items[K].LW := Items[K].Main;
            Items[K].LH := P^.Base.Box.Height;
          end;
          Items[K].Cross := Items[K].LH;
          Items[K].CrossAuto := True;
        end;
      end;
    end;

    LineMax := 0;
    for K := AFrom to ATo do
      LineMax := Math.Max(LineMax, Items[K].Cross + Items[K].MarginCross);

    if (not Wrap) and CrossKnown then
      LineCross := AvailCross
    else
      LineCross := LineMax;

    Free := 0;
    if MainFinite then
      Free := Math.Max(0, AvailMain - Used);

    Off := 0;
    GapExtra := 0;

    case E^.Properties.Style.JustifyContent of
      jcEnd:
        Off := Free;
      jcCenter:
        Off := Free / 2;
      jcSpaceBetween:
        if Count > 1 then
          GapExtra := Free / (Count - 1);
      jcSpaceAround: begin
        GapExtra := Free / Count;
        Off := GapExtra / 2;
      end;
      jcSpaceEvenly: begin
        GapExtra := Free / (Count + 1);
        Off := GapExtra;
      end;
    end;

    Cursor := Off;

    for K := 0 to Count - 1 do begin
      if Rev then
        J := ATo - K
      else
        J := AFrom + K;

      with Items[J] do begin
        P := Items[J].P;

        if Align = alStretch then
          if (IsRow and CrossAuto) or (not IsRow and Items[J].CrossAuto) then
            Cross := LineCross - MarginCross;

        case Align of
          alEnd:
            PosCross := LineCross - Cross - MarginCross;
          alCenter:
            PosCross := (LineCross - Cross - MarginCross) / 2;
        else
          PosCross := 0;
        end;

        PosCross += CrossCursor;
        CrossReach := Math.Max(CrossReach, PosCross + Cross + MarginCross);
        PosMain := Cursor;
        Cursor += OuterMain(Items[J]) + MainGap + GapExtra;

        if IsRow then begin
          W := Main;
          H := Cross;
        end else begin
          W := Cross;
          H := Main;
        end;

        if not (Laid and (LW = W) and (LH = H)) then
          LayoutNode(P, W, H, False);

        if IsRow then begin
          P^.Base.Box.Left := Round(InsetLeft(E) + PosMain + P^.Base.Box.Margins.Left);
          P^.Base.Box.Top := Round(InsetTop(E) + PosCross + P^.Base.Box.Margins.Top);
        end else begin
          P^.Base.Box.Left := Round(InsetLeft(E) + PosCross + P^.Base.Box.Margins.Left);
          P^.Base.Box.Top := Round(InsetTop(E) + PosMain + P^.Base.Box.Margins.Top);
        end;
      end;
    end;

    MaxMain := Math.Max(MaxMain, Used);
    CrossCursor += LineCross + CrossGap;
  end;

begin
  with E^.Properties.Style do begin
    IsRow := FlexDirection in [fdRow, fdRowReverse];
    Rev := FlexDirection in [fdRowReverse, fdColumnReverse];
    Wrap := FlexWrap = fwWrap;
    MainGap := IfThen(IsRow, ColumnGap, RowGap);
    CrossGap := IfThen(IsRow, RowGap, ColumnGap);
  end;

  if IsRow then begin
    MainFinite := True;
    AvailMain := CW;
    CrossKnown := not AutoH;
    AvailCross := CH;
  end else begin
    MainFinite := not AutoH;
    AvailMain := CH;
    CrossKnown := True;
    AvailCross := CW;
  end;

  SetLength(Items, Length(E^.Children));
  N := 0;
  for I := 0 to High(E^.Children) do begin
    P := E^.Children[I];

    if not InFlow(E, P, I) then
      continue;

    Items[N] := Default(TFlexItem);
    Items[N].P := P;
    Items[N].Grow := P^.Properties.Style.FlexGrow;
    Items[N].Shrink := P^.Properties.Style.FlexShrink;
    if (not IsRow) and (P^.Properties.Control in [ckLabel, ckCheckbox, ckRadio]) and
      (P^.Properties.Style.MinHeight.Kind = lkAuto) then
      Items[N].Shrink := 0;

    if P^.Properties.Style.AlignSelf <> alAuto then
      Items[N].Align := P^.Properties.Style.AlignSelf
    else
      Items[N].Align := E^.Properties.Style.AlignItems;

    if IsRow then begin
      Items[N].MarginMain := MarginH(P);
      Items[N].MarginCross := MarginV(P);
    end else begin
      Items[N].MarginMain := MarginV(P);
      Items[N].MarginCross := MarginH(P);

      HasSpec := SpecSize(P, True, CW, True, W);
      if HasSpec then begin
        Items[N].CrossAuto := False;
      end else if Items[N].Align = alStretch then begin
        W := CW - MarginH(P);
        Items[N].CrossAuto := True;
      end else begin
        W := Math.Min(MaxContentW(P), Math.Max(0, CW - MarginH(P)));
        Items[N].CrossAuto := False;
      end;

      ApplyMinMax(P, True, CW, True, W);
      Items[N].Cross := W;
    end;

    Items[N].Main := BasisOf(Items[N]);
    ApplyMinMax(P, IsRow, AvailMain, MainFinite, Items[N].Main);
    Inc(N);
  end;
  SetLength(Items, N);

  CrossCursor := 0;
  CrossReach := 0;
  MaxMain := 0;
  LineStart := 0;
  Sum := 0;

  if Length(Items) > 0 then begin
    for I := 0 to High(Items) do begin
      MC := OuterMain(Items[I]);

      if Wrap and MainFinite and (I > LineStart) and
        (Sum + MainGap + MC > AvailMain) then begin
          FinishLine(LineStart, I - 1);
          LineStart := I;
          Sum := 0;
      end;

      if I > LineStart then
        Sum += MainGap;
      Sum += MC;
    end;

    FinishLine(LineStart, High(Items));
    CrossCursor -= CrossGap;
    CrossCursor := Math.Max(CrossCursor, CrossReach);
  end else
    CrossCursor := 0;

  if IsRow then begin
    AContentW := MaxMain;
    AContentH := CrossCursor;
  end else begin
    AContentW := CrossCursor;
    AContentH := MaxMain;
  end;
end;

procedure LayoutGrid(E: PTopazUIElement; CW, CH: Double; AutoH: Boolean;
  out AContentW, AContentH: Double);
var
  Places: TTopazUIGridPlaces;
  NRows, NCols, I, C, R, K: Integer;
  ColW, RowH, ColX, RowY: array of Double;
  FrSum, Fixed, Remaining, W, H, X, Y, CellW, CellH, V: Double;
  P: PTopazUIElement;
  L: TTopazUILength;
  Align: TTopazUIAlign;
begin
  PlaceGrid(E, Places, NRows, NCols);
  SetLength(ColW, NCols);
  SetLength(RowH, NRows);
  SetLength(ColX, NCols);
  SetLength(RowY, NRows);

  with E^.Properties.Style do begin
    Fixed := ColumnGap * (NCols - 1);
    FrSum := 0;

    for C := 0 to NCols - 1 do begin
      if C <= High(GridColumns) then
        L := GridColumns[C]
      else
        L := TTopazUILength.Fr(1);

      case L.Kind of
        lkPx:
          ColW[C] := L.Value;
        lkPercent:
          ColW[C] := CW * L.Value / 100;
        lkFr: begin
          ColW[C] := -1;
          FrSum += L.Value;
        end;
      else
        ColW[C] := 0;
        for I := 0 to High(E^.Children) do
          if (Places[I].Col = C) and (Places[I].ColSpan = 1) then
            ColW[C] := Math.Max(ColW[C], OuterMaxW(E^.Children[I]));
      end;

      if ColW[C] >= 0 then
        Fixed += ColW[C];
    end;

    Remaining := Math.Max(0, CW - Fixed);

    for C := 0 to NCols - 1 do
      if ColW[C] < 0 then begin
        if C <= High(GridColumns) then
          V := GridColumns[C].Value
        else
          V := 1;
        ColW[C] := IfThen(FrSum > 0, Remaining * V / FrSum, 0);
      end;

    X := 0;
    for C := 0 to NCols - 1 do begin
      ColX[C] := X;
      X += ColW[C] + ColumnGap;
    end;

    for R := 0 to NRows - 1 do begin
      if R <= High(GridRows) then
        L := GridRows[R]
      else
        L := TTopazUILength.Auto;

      case L.Kind of
        lkPx:
          RowH[R] := L.Value;
        lkPercent:
          RowH[R] := IfThen(AutoH, 0, CH * L.Value / 100);
      else
        RowH[R] := 0;
      end;
    end;

    for I := 0 to High(E^.Children) do begin
      if Places[I].Col < 0 then
        continue;

      P := E^.Children[I];
      R := Places[I].Row;

      if (Places[I].RowSpan <> 1) or
        ((R <= High(GridRows)) and (GridRows[R].Kind in [lkPx, lkPercent])) then
          continue;

      CellW := ColW[Places[I].Col];
      for K := 1 to Places[I].ColSpan - 1 do
        CellW += ColumnGap + ColW[Places[I].Col + K];
      CellW -= MarginH(P);

      if not SpecSize(P, True, CellW, True, W) then
        W := CellW;
      ApplyMinMax(P, True, CellW, True, W);

      if SpecSize(P, False, 0, False, H) then
        ApplyMinMax(P, False, 0, False, H)
      else begin
        LayoutNode(P, W, 0, True);
        H := P^.Base.Box.Height;
      end;

      RowH[R] := Math.Max(RowH[R], H + MarginV(P));
    end;

    Y := 0;
    for R := 0 to NRows - 1 do begin
      RowY[R] := Y;
      Y += RowH[R] + RowGap;
    end;

    AContentW := X - ColumnGap;
    AContentH := Y - RowGap;

    if NRows = 0 then
      AContentH := 0;

    for I := 0 to High(E^.Children) do begin
      if Places[I].Col < 0 then
        continue;

      P := E^.Children[I];
      C := Places[I].Col;
      R := Places[I].Row;

      CellW := ColW[C];
      for K := 1 to Places[I].ColSpan - 1 do
        CellW += ColumnGap + ColW[C + K];

      CellH := 0;
      for K := 0 to Places[I].RowSpan - 1 do
        if R + K < NRows then
          CellH += RowH[R + K] + IfThen(K > 0, RowGap, 0);

      CellW -= MarginH(P);
      CellH -= MarginV(P);

      if not SpecSize(P, True, CellW, True, W) then
        W := CellW;
      ApplyMinMax(P, True, CellW, True, W);

      if P^.Properties.Style.AlignSelf <> alAuto then
        Align := P^.Properties.Style.AlignSelf
      else
        Align := AlignItems;

      if SpecSize(P, False, CellH, True, H) then
        ApplyMinMax(P, False, CellH, True, H)
      else if Align = alStretch then
        H := CellH
      else begin
        LayoutNode(P, W, 0, True);
        H := P^.Base.Box.Height;
      end;

      LayoutNode(P, W, H, False);

      Y := 0;
      case Align of
        alEnd:
          Y := CellH - H;
        alCenter:
          Y := (CellH - H) / 2;
      end;

      P^.Base.Box.Left := Round(InsetLeft(E) + ColX[C] + P^.Base.Box.Margins.Left);
      P^.Base.Box.Top := Round(InsetTop(E) + RowY[R] + Y + P^.Base.Box.Margins.Top);
    end;
  end;
end;

procedure LayoutNode(E: PTopazUIElement; BW, BH: Double; AutoH: Boolean);
var
  CW, CH, ContentW, ContentH, Total: Double;
begin
  if E^.FLayoutValid and (E^.FLayoutWidth = BW) and
    (E^.FLayoutHeight = BH) and (E^.FLayoutAutoHeight = AutoH) then
      exit;

  E^.FLayoutValid := False;
  E^.FLayoutWidth := BW;
  E^.FLayoutHeight := BH;
  E^.FLayoutAutoHeight := AutoH;
  E^.Base.Box.Width := Round(BW);
  CW := Math.Max(0, BW - InsetH(E));
  CH := Math.Max(0, BH - InsetV(E));
  ContentW := 0;
  ContentH := 0;

  if Length(E^.Children) > 0 then begin
    case E^.Properties.Style.Display of
      udFlex:
        LayoutFlex(E, CW, CH, AutoH, ContentW, ContentH);
      udGrid:
        LayoutGrid(E, CW, CH, AutoH, ContentW, ContentH);
    else
      LayoutBlock(E, CW, CH, AutoH, ContentW, ContentH);
    end;
  end;

  if AutoH then begin
    if Length(E^.Children) = 0 then
      Total := LeafSize(E, BW).Y
    else
      Total := ContentH + InsetV(E);

    ApplyMinMax(E, False, 0, False, Total);
    BH := Total;
    CH := Math.Max(0, BH - InsetV(E));
  end;

  E^.Base.Box.Height := Round(BH);

  if Length(E^.Children) > 0 then begin
    LayoutAbsolute(E, CW + E^.Base.Box.Padding.Left + E^.Base.Box.Padding.Right,
      CH + E^.Base.Box.Padding.Top + E^.Base.Box.Padding.Bottom);
    ApplyRelative(E);
  end;

  E^.Properties.ContentWidth := ContentW + InsetH(E);
  E^.Properties.ContentHeight := ContentH + InsetV(E);

  with E^.Properties do begin
    if ContentWidth - BW < 1 then
      ScrollX := 0
    else
      ScrollX := Math.Max(0, Math.Min(ScrollX, ContentWidth - BW));
    if ContentHeight - BH < 1 then
      ScrollY := 0
    else
      ScrollY := Math.Max(0, Math.Min(ScrollY, ContentHeight - BH));
  end;

  E^.FLayoutValid := True;
end;

procedure SyncNativeTree(AElement: PTopazUIElement);
var
  I: SizeInt;
begin
  if (AElement^.Properties.Kind = ekNative) and AElement^.Base.Initialized then
    NativeUpdate(AElement);

  for I := 0 to High(AElement^.Children) do
    SyncNativeTree(AElement^.Children[I]);
end;

procedure RefreshScrolledElement(AElement: PTopazUIElement);
begin
  PlatformAnimateScrollbar(AElement);
  {$ifdef Windows}
  if Assigned(AElement^.Window) then
    Win32QueueScroll(AElement^.Window, AElement);
  {$else}
  SyncNativeTree(AElement);
  AElement^.Invalidate;
  {$endif}
end;

function TTopazUIElement.ApplyScroll: Boolean;
begin
  Result := Assigned(Window) and (Window^.Base.Handle <> 0) and
    (Window^.ElementUpdateDepth = 0) and FLayoutValid;
  if not Result then
    exit;
  with Properties do begin
    ScrollX := Math.Max(0, Math.Min(ScrollX, ContentWidth - FLayoutWidth));
    ScrollY := Math.Max(0, Math.Min(ScrollY, ContentHeight - Base.Box.Height));
  end;
  {$ifdef Windows}
  Win32QueueScroll(Window, @Self);
  {$else}
  SyncNativeTree(@Self);
  Invalidate;
  {$endif}
end;

procedure TTopazUIElement.Layout;
begin
  ClearLayoutMeasurements(@Self);
  LayoutNode(@Self, Base.Box.Width, Base.Box.Height, False);
  SyncNativeTree(@Self);
  Invalidate;
end;

function TTopazUIElement.AbsoluteOrigin: TPointF;
var
  Cur: PTopazUIElement;
  Client: TTopazUIRect;
begin
  Result := TPointF.Create(0, 0);
  Cur := @Self;

  while Assigned(Cur) do begin
    Result.X += Cur^.Base.Box.Left;
    Result.Y += Cur^.Base.Box.Top;

    case Cur^.ParentType of
      eptElement: begin
        Cur := Cur^.ParentElement;
        if Cur^.Properties.Style.Overflow = ovScroll then begin
          Result.X -= Cur^.Properties.ScrollX;
          Result.Y -= Cur^.Properties.ScrollY;
        end;
      end;
      eptWindow: begin
        Client := WindowClientRect(Cur^.ParentWindow);
        Result.X += Client.Left;
        Result.Y += Client.Top;
        break;
      end;
    else
      break;
    end;
  end;
end;

function TTopazUIElement.AbsoluteBounds: TTopazUIRect;
var
  O: TPointF;
begin
  O := AbsoluteOrigin;
  Result := TTopazUIRect.Bounds(O.X, O.Y, Base.Box.Width, Base.Box.Height);
end;

function SortedChildren(E: PTopazUIElement): TTopazUIElements;
var
  I: SizeInt;
  Scratch: TTopazUIElements;

  procedure Sort(ALeft, ARight: SizeInt);
  var
    Mid, L, R, K: SizeInt;
  begin
    if ARight - ALeft < 2 then
      exit;
    Mid := ALeft + (ARight - ALeft) div 2;
    Sort(ALeft, Mid);
    Sort(Mid, ARight);
    if Result[Mid - 1]^.Properties.Style.ZIndex <=
      Result[Mid]^.Properties.Style.ZIndex then
      exit;
    L := ALeft;
    R := Mid;
    for K := ALeft to ARight - 1 do
      if (L < Mid) and ((R >= ARight) or
        (Result[L]^.Properties.Style.ZIndex <= Result[R]^.Properties.Style.ZIndex)) then begin
        Scratch[K] := Result[L];
        Inc(L);
      end else begin
        Scratch[K] := Result[R];
        Inc(R);
      end;
    for K := ALeft to ARight - 1 do
      Result[K] := Scratch[K];
  end;

begin
  Result := E^.Children;

  for I := 1 to High(Result) do
    if Result[I - 1]^.Properties.Style.ZIndex > Result[I]^.Properties.Style.ZIndex then begin
      Result := Copy(E^.Children);
      SetLength(Scratch, Length(Result));
      Sort(0, Length(Result));
      exit;
    end;
end;

function ChildIndex(AParent, AChild: PTopazUIElement): SizeInt;
begin
  for Result := 0 to High(AParent^.Children) do
    if AParent^.Children[Result] = AChild then
      exit;

  Result := -1;
end;

procedure ScrollbarGeometry(const ABounds: TTopazUIRect; AVertical: Boolean;
  AContent, AViewport, AOffset: Double; out ATrack, AThumb: TTopazUIRect);
var
  Size, Length, ThumbLength, Position: Double;
begin
  ATrack := ABounds;
  if AVertical then begin
    Size := ABounds.Width;
    Length := ABounds.Height;
  end else begin
    Size := ABounds.Height;
    Length := ABounds.Width;
  end;
  Size := Math.Min(Size, Length / 2);
  Length := Math.Max(0, Length - Size * 2);
  ThumbLength := Math.Min(Length, Math.Max(Size * 3, Length * AViewport / Math.Max(1, AContent)));
  Position := Size + (Length - ThumbLength) *
    Math.Max(0, Math.Min(1, AOffset / Math.Max(1, AContent - AViewport)));
  if AVertical then
    AThumb := TTopazUIRect.Bounds(ABounds.Left + ABounds.Width / 4,
      ABounds.Top + Position, ABounds.Width / 2, ThumbLength)
  else
    AThumb := TTopazUIRect.Bounds(ABounds.Left + Position,
      ABounds.Top + ABounds.Height / 4, ThumbLength, ABounds.Height / 2);
end;

procedure DrawStyledScrollbar(var ACanvas: TTopazUIElementCanvas;
  const AStyle: TTopazUIScrollbarStyle; const ATrack, AThumb: TTopazUIRect;
  AVertical, AHovered, APressed: Boolean; AOpacity: Double = 1;
  AExpansion: Double = 1);
var
  Brush: TTopazUIElementShapeBrush;
  TrackColor, ThumbColor: TTopazUIColor;
  Size, Center, Start, Finish: Double;
  Thumb: TTopazUIRect;

  function Fade(AColor: TTopazUIColor; AAlpha: Double): TTopazUIColor;
  begin
    Result := (AColor and $FFFFFF00) or
      TTopazUIColor(Round((AColor and $FF) * Math.Max(0, Math.Min(1, AAlpha))));
  end;
begin
  if (ATrack.Width <= 0) or (ATrack.Height <= 0) or (AOpacity <= 0) then
    exit;
  TrackColor := AStyle.TrackColor;
  ThumbColor := AStyle.ThumbColor;
  if AStyle.AutoColor then begin
    if Assigned(ACanvas.Window) and (weDark in ACanvas.Window^.Effects) then begin
      TrackColor := $2C2C2CF5;
      if APressed then
        ThumbColor := $FFFFFFCC
      else if AHovered then
        ThumbColor := $FFFFFFB3
      else
        ThumbColor := $FFFFFF99;
    end else begin
      TrackColor := $F3F3F3F5;
      if APressed then
        ThumbColor := $00000099
      else if AHovered then
        ThumbColor := $00000080
      else
        ThumbColor := $00000073;
    end;
  end;
  if AVertical then
    Size := ATrack.Width
  else
    Size := ATrack.Height;
  Brush.SetSolid(Fade(TrackColor, AOpacity * AExpansion));
  ACanvas.FillRoundRect(ATrack, Size / 2, Brush);
  Thumb := AThumb;
  if AVertical then begin
    Center := (Thumb.Left + Thumb.Right) / 2;
    Thumb.Left := Center - Size * (1 / 12 + AExpansion / 6);
    Thumb.Right := Center + Size * (1 / 12 + AExpansion / 6);
  end else begin
    Center := (Thumb.Top + Thumb.Bottom) / 2;
    Thumb.Top := Center - Size * (1 / 12 + AExpansion / 6);
    Thumb.Bottom := Center + Size * (1 / 12 + AExpansion / 6);
  end;
  Brush.SetSolid(Fade(ThumbColor, AOpacity));
  ACanvas.FillRoundRect(Thumb, Size / 4, Brush);
  if AExpansion <= 0 then
    exit;
  ThumbColor := Fade(ThumbColor, AOpacity * AExpansion);
  if AVertical then begin
    Center := (ATrack.Left + ATrack.Right) / 2;
    Start := ATrack.Top + Size / 2;
    Finish := ATrack.Bottom - Size / 2;
    ACanvas.DrawLine(Center - Size / 6, Start + Size / 12,
      Center, Start - Size / 12, ThumbColor, 1);
    ACanvas.DrawLine(Center, Start - Size / 12,
      Center + Size / 6, Start + Size / 12, ThumbColor, 1);
    ACanvas.DrawLine(Center - Size / 6, Finish - Size / 12,
      Center, Finish + Size / 12, ThumbColor, 1);
    ACanvas.DrawLine(Center, Finish + Size / 12,
      Center + Size / 6, Finish - Size / 12, ThumbColor, 1);
  end else begin
    Center := (ATrack.Top + ATrack.Bottom) / 2;
    Start := ATrack.Left + Size / 2;
    Finish := ATrack.Right - Size / 2;
    ACanvas.DrawLine(Start + Size / 12, Center - Size / 6,
      Start - Size / 12, Center, ThumbColor, 1);
    ACanvas.DrawLine(Start - Size / 12, Center,
      Start + Size / 12, Center + Size / 6, ThumbColor, 1);
    ACanvas.DrawLine(Finish - Size / 12, Center - Size / 6,
      Finish + Size / 12, Center, ThumbColor, 1);
    ACanvas.DrawLine(Finish + Size / 12, Center,
      Finish - Size / 12, Center + Size / 6, ThumbColor, 1);
  end;
end;

function ElementScrollBar(E: PTopazUIElement; AVertical: Boolean;
  out ATrack, AThumb: TTopazUIRect): Boolean;
var
  W, H, Size, ViewLength, ContentLength, Offset: Double;
begin
  Result := False;
  if not E^.Properties.ScrollBars or
    (E^.Properties.Style.Overflow <> ovScroll) then
    exit;
  W := E^.Base.Box.Width;
  H := E^.Base.Box.Height;
  Size := E^.Properties.Style.Scrollbar.Thickness;
  if Size <= 0 then
    exit;
  if AVertical then begin
    ViewLength := H;
    ContentLength := E^.Properties.ContentHeight;
    Offset := E^.Properties.ScrollY;
    if E^.Properties.ContentWidth > W + 1 then
      H := Math.Max(0, H - Size);
    ATrack := TTopazUIRect.Bounds(Math.Max(0, W - Size), 0, Math.Min(Size, W), H);
  end else begin
    ViewLength := W;
    ContentLength := E^.Properties.ContentWidth;
    Offset := E^.Properties.ScrollX;
    if E^.Properties.ContentHeight > H + 1 then
      W := Math.Max(0, W - Size);
    ATrack := TTopazUIRect.Bounds(0, Math.Max(0, H - Size), W, Math.Min(Size, H));
  end;
  if (ContentLength <= ViewLength + 1) or (W <= 0) or (H <= 0) then
    exit;
  ScrollbarGeometry(ATrack, AVertical, ContentLength, ViewLength, Offset, ATrack, AThumb);
  Result := True;
end;

function TTopazUIElement.HitTest(AX, AY: Double): PTopazUIElement;
var
  Kids: TTopazUIElements;
  I, Idx: SizeInt;
  LX, LY: Double;
  Track, Thumb: TTopazUIRect;
begin
  Result := nil;

  if not Properties.Visible or (Properties.Style.Display = udNone) or Properties.HitTransparent then
    exit;

  if (AX < 0) or (AY < 0) or (AX >= Base.Box.Width) or (AY >= Base.Box.Height) then
    exit;

  LX := AX;
  LY := AY;
  if (ElementScrollBar(@Self, True, Track, Thumb) and Track.Contains(AX, AY)) or
    (ElementScrollBar(@Self, False, Track, Thumb) and Track.Contains(AX, AY)) then
    exit(@Self);
  if (Properties.Control = ckGroupBox) and (ElemText(@Self) <> '') and
    (AY < InsetTop(@Self)) then
    exit(@Self);

  if Properties.Style.Overflow = ovScroll then begin
    LX += Properties.ScrollX;
    LY += Properties.ScrollY;
  end;

  Kids := SortedChildren(@Self);

  for I := High(Kids) downto 0 do begin
    Idx := -1;
    if (Properties.Control = ckTabView) and
      (Properties.SelectedIndex >= 0) and (Properties.SelectedIndex < Length(Children)) and
      (Kids[I] = Children[Properties.SelectedIndex]) then
      Idx := Properties.SelectedIndex;
    if IsLaidOut(@Self, Kids[I], Idx) then begin
      Result := Kids[I]^.HitTest(LX - Kids[I]^.Base.Box.Left, LY - Kids[I]^.Base.Box.Top);
      if Assigned(Result) then
        exit;
    end;
  end;

  Result := @Self;
end;

function IsTransparentBrush(const ABrush: TTopazUIElementShapeBrush): Boolean;
begin
  Result := (ABrush.Kind = bkSolid) and ABrush.Color.IsTransparent;
end;

procedure PaintElementShadow(AElement: PTopazUIElement; var ACanvas: TTopazUIElementCanvas);
var
  Caster: TTopazUIElementShapeBrush;
begin
  with AElement^.Properties.Style do begin
    Caster := Shape.Fill;
    if IsTransparentBrush(Caster) then
      Caster.SetSolid($FFFFFFFF);
    ACanvas.Save;
    ACanvas.SetShadow(ShadowColor, ShadowBlur, ShadowX, ShadowY);
    ACanvas.FillRoundRect(TTopazUIRect.Bounds(0, 0, AElement^.Base.Box.Width,
      AElement^.Base.Box.Height), Shape.Radius, Caster);
    ACanvas.ClearShadow;
    ACanvas.Restore;
  end;
end;

procedure TopazUIApplyDecorations(AElement: PTopazUIElement);
var
  I: SizeInt;
  Size: Double;
  Line: TTopazUIElementTextDecoration;
begin
  if Length(AElement^.Properties.Text.Parts) = 0 then
    AElement^.SetText('');
  for I := 0 to High(AElement^.Properties.Text.Parts) do
    with AElement^.Properties.Text.Parts[I] do begin
      Decoration := nil;
      if AElement^.Properties.Options.Underline then begin
        Line := TTopazUIElementTextDecoration.Create(Color, tdsSolid, 2, 1);
        Decoration.Add(Line);
      end;
      if AElement^.Properties.Options.Strikethrough then begin
        Size := Font.Size;
        if Size <= 0 then
          Size := 13;
        Line := TTopazUIElementTextDecoration.Create(Color, tdsSolid, -Size * 0.3, 1, False);
        Decoration.Add(Line);
      end;
    end;
end;

procedure TopazUIForceDrawn(AElement: PTopazUIElement);
begin
  if AElement^.Properties.Kind <> ekNative then
    exit;
  if AElement^.Base.Handle <> 0 then
    NativeDestroy(AElement);
  AElement^.Properties.Kind := ekDrawn;
end;

procedure PaintSeparatorLine(AElement: PTopazUIElement; var ACanvas: TTopazUIElementCanvas;
  W, H: Double);
var
  Horizontal: Boolean;
  Position, Length_, Thickness, Dash, Gap, Piece, Stop: Double;
  Segment: TTopazUIRect;
begin
  with AElement^.Properties, Options do begin
    Horizontal := W >= H;
    Length_ := IfThen(Horizontal, W, H);
    Thickness := IfThen(Horizontal, H, W);
    Position := InsetStart;
    Stop := Length_ - InsetEnd;
    if LineStyle = 'dashed' then begin
      Dash := 6;
      Gap := 4;
    end else if LineStyle = 'dotted' then begin
      Dash := Thickness;
      Gap := Thickness;
    end else begin
      Dash := Length_;
      Gap := 0;
    end;
    if (LineStyle = 'dashed') or (LineStyle = 'dotted') then begin
      if DashLength > 0 then
        Dash := DashLength;
      if GapLength > 0 then
        Gap := GapLength;
    end;
    Dash := Math.Max(0.5, Dash);
    while Position < Stop do begin
      Piece := Math.Min(Dash, Stop - Position);
      if Horizontal then
        Segment := TTopazUIRect.Bounds(Position, 0, Piece, Thickness)
      else
        Segment := TTopazUIRect.Bounds(0, Position, Thickness, Piece);
      if RoundedEnds then
        ACanvas.FillRoundRect(Segment, Math.Min(Thickness, Piece) / 2, Style.Shape.Fill)
      else
        ACanvas.FillRect(Segment, Style.Shape.Fill);
      Position += Dash + Math.Max(0, Gap);
    end;
  end;
end;

procedure PaintFittedImage(AElement: PTopazUIElement; var ACanvas: TTopazUIElementCanvas;
  const AArea: TTopazUIRect);
var
  Size: TPointF;
  Scale, W, H: Double;
  Fit: UnicodeString;
begin
  with AElement^.Properties do begin
    Fit := Options.ImageFit;
    Size := TopazUIImageSize(Image);
    ACanvas.Save;
    ACanvas.ClipRoundRect(AArea, Style.Shape.Radius);
    if (Fit = '') or (Fit = 'stretch') or (Size.X <= 0) or (Size.Y <= 0) then
      ACanvas.DrawImage(Image, AArea)
    else begin
      if Fit = 'contain' then
        Scale := Math.Min(AArea.Width / Size.X, AArea.Height / Size.Y)
      else if Fit = 'cover' then
        Scale := Math.Max(AArea.Width / Size.X, AArea.Height / Size.Y)
      else
        Scale := 1;
      W := Size.X * Scale;
      H := Size.Y * Scale;
      ACanvas.DrawImage(Image, TTopazUIRect.Bounds(AArea.Left + (AArea.Width - W) / 2,
        AArea.Top + (AArea.Height - H) / 2, W, H));
    end;
    ACanvas.Restore;
  end;
end;

procedure PaintElementEdges(AElement: PTopazUIElement; var ACanvas: TTopazUIElementCanvas;
  W, H: Double);
var
  Brush: TTopazUIElementShapeBrush;
  Color: TTopazUIColor;
  Inset: Double;
begin
  with AElement^.Properties, Options do begin
    Color := EdgeColor;
    if Color = 0 then
      Color := TOPAZ_COLOR_BORDER;
    Brush.SetSolid(Color);
    if EdgeTop > 0 then
      ACanvas.FillRect(TTopazUIRect.Bounds(0, 0, W, EdgeTop), Brush);
    if EdgeRight > 0 then
      ACanvas.FillRect(TTopazUIRect.Bounds(W - EdgeRight, 0, EdgeRight, H), Brush);
    if EdgeBottom > 0 then
      ACanvas.FillRect(TTopazUIRect.Bounds(0, H - EdgeBottom, W, EdgeBottom), Brush);
    if EdgeLeft > 0 then
      ACanvas.FillRect(TTopazUIRect.Bounds(0, 0, EdgeLeft, H), Brush);
    if InnerFrameWidth > 0 then begin
      Color := InnerFrameColor;
      if Color = 0 then
        Color := TOPAZ_COLOR_BORDER;
      Inset := InnerFrameInset + InnerFrameWidth / 2;
      if (W > 2 * Inset) and (H > 2 * Inset) then
        ACanvas.StrokeRoundRect(TTopazUIRect.Bounds(Inset, Inset, W - 2 * Inset, H - 2 * Inset),
          Math.Max(0, Style.Shape.Radius - Inset), Color, InnerFrameWidth);
    end;
  end;
end;

function SwitchColor(AValue, ADefault: TTopazUIColor): TTopazUIColor; inline;
begin
  if AValue = 0 then
    Result := ADefault
  else
    Result := AValue;
end;

procedure PaintStyledSwitch(AElement: PTopazUIElement; var ACanvas: TTopazUIElementCanvas;
  W, H: Double);
var
  Brush: TTopazUIElementShapeBrush;
  Track, Width, Y, Knob, Radius: Double;
  Caption_: UnicodeString;
  Block: TTopazUIElementTextBlock;
  Thumb, TextColor: TTopazUIColor;
  Area: TTopazUIRect;
begin
  with AElement^.Properties, Options do begin
    if TrackHeight > 0 then
      Track := TrackHeight
    else
      Track := Math.Min(H, 20);
    if TrackWidth > 0 then
      Width := TrackWidth
    else
      Width := 40;
    Width := Math.Max(Width, Track);
    Y := (H - Track) / 2;
    Knob := Math.Max(2, Track - 8);
    if SquareShape then
      Radius := 3
    else
      Radius := Track / 2;
    Area := TTopazUIRect.Bounds(0.5, Y + 0.5, Width - 1, Track - 1);
    if Checked then begin
      Brush.SetSolid(SwitchColor(OnColor, TOPAZ_COLOR_ACCENT));
      Thumb := SwitchColor(ThumbColor, $FFFFFFFF);
      Caption_ := OnText;
      TextColor := $FFFFFFFF;
    end else begin
      Brush.SetSolid(SwitchColor(OffColor, 0));
      Thumb := SwitchColor(OffThumbColor, $5A5A5AFF);
      Caption_ := OffText;
      TextColor := $404040FF;
    end;
    if Checked or (OffColor <> 0) then
      ACanvas.FillRoundRect(Area, Radius, Brush);
    if TrackFrameColor <> 0 then
      ACanvas.StrokeRoundRect(Area, Radius, TrackFrameColor, 1)
    else if not Checked then
      ACanvas.StrokeRoundRect(Area, Radius, $6B6B6BFF, 1);
    if Caption_ <> '' then begin
      Block := MakeTextBlock(Caption_, TextColor, tpCenter, tpCenter, Math.Max(8, Track / 2));
      if Checked then
        ACanvas.DrawText(Block, TTopazUIRect.Bounds(2, Y, Math.Max(0, Width - Knob - 8), Track))
      else
        ACanvas.DrawText(Block, TTopazUIRect.Bounds(Knob + 6, Y, Math.Max(0, Width - Knob - 8), Track));
    end;
    Brush.SetSolid(Thumb);
    if Checked then
      Area := TTopazUIRect.Bounds(Width - 4 - Knob, Y + (Track - Knob) / 2, Knob, Knob)
    else
      Area := TTopazUIRect.Bounds(4, Y + (Track - Knob) / 2, Knob, Knob);
    if SquareShape then
      ACanvas.FillRoundRect(Area, 2, Brush)
    else
      ACanvas.FillEllipse(Area, Brush);
  end;
end;

procedure PaintDefault(AElement: PTopazUIElement; var ACanvas: TTopazUIElementCanvas);
var
  W, H, BW, X, Y, Track: Double;
  Rect, Inner: TTopazUIRect;
  I: SizeInt;
  Sel: Boolean;
  Brush: TTopazUIElementShapeBrush;
  Block: TTopazUIElementTextBlock;
  Cur: Double;
begin
  W := AElement^.Base.Box.Width;
  H := AElement^.Base.Box.Height;

  with AElement^.Properties, Style do begin
    Rect := TTopazUIRect.Bounds(0, 0, W, H);
    BW := Shape.BorderWidth;

    if not IsTransparentBrush(Shape.Fill) then
      ACanvas.FillRoundRect(Rect, Shape.Radius, Shape.Fill);

    if (BW > 0) and not Shape.BorderColor.IsTransparent then
      ACanvas.StrokeRoundRect(Rect.Inflate(-BW / 2, -BW / 2), Math.Max(0, Shape.Radius - BW / 2),
        Shape.BorderColor, BW);

    Inner := TTopazUIRect.Create(InsetLeft(AElement), InsetTop(AElement),
      W - InsetLeft(AElement) - AElement^.Base.Box.Padding.Right - BW,
      H - InsetTop(AElement) - AElement^.Base.Box.Padding.Bottom - BW);

    case Control of
      ckLabel:
        ACanvas.DrawText(Text, Inner);
      ckContainer, ckScrollView:
        if (Length(Text.Parts) > 0) and (Text.Parts[0].Content <> '') then
          ACanvas.DrawText(Text, Inner);
      ckGroupBox:
        if (Length(Text.Parts) > 0) and (Text.Parts[0].Content <> '') then
          ACanvas.DrawText(Text, TTopazUIRect.Create(14, 2, W - 14,
            2 + GroupCaptionHeight(AElement)));
      ckSeparator:
        if Options.Active then
          PaintSeparatorLine(AElement, ACanvas, W, H)
        else
          ACanvas.FillRect(Rect, Shape.Fill);
      ckImage:
        if Assigned(Image) then
          if Options.Active then
            PaintFittedImage(AElement, ACanvas, Inner)
          else
            ACanvas.DrawImage(Image, Inner);
      ckSwitch:
        if Options.Active then
          PaintStyledSwitch(AElement, ACanvas, W, H)
        else begin
        Track := Math.Min(H, 20);
        Y := (H - Track) / 2;
        if Checked then begin
          Brush.SetSolid(TOPAZ_COLOR_ACCENT);
          ACanvas.FillRoundRect(TTopazUIRect.Bounds(0, Y, 40, Track), Track / 2, Brush);
          Brush.SetSolid($FFFFFFFF);
          X := 40 - 4 - 12;
        end else begin
          ACanvas.StrokeRoundRect(TTopazUIRect.Bounds(0.5, Y + 0.5, 39, Track - 1), (Track - 1) / 2,
            $6B6B6BFF, 1);
          Brush.SetSolid($5A5A5AFF);
          X := 4;
        end;
        ACanvas.FillEllipse(TTopazUIRect.Bounds(X, Y + 4, 12, 12), Brush);
      end;
      ckListBox: begin
        ACanvas.Save;
        ACanvas.ClipRoundRect(Rect, Shape.Radius);

        for I := Math.Max(0, Floor((ScrollY - 2) / LISTBOX_ROW_HEIGHT)) to High(Items) do begin
          Y := 2 + I * LISTBOX_ROW_HEIGHT - ScrollY;
          if Y > H then
            break;
          if Y + LISTBOX_ROW_HEIGHT < 0 then
            continue;

          Sel := I = SelectedIndex;
          if Sel then begin
            Brush.SetSolid(TOPAZ_COLOR_ACCENT);
            ACanvas.FillRect(TTopazUIRect.Bounds(2, Y, W - 4, LISTBOX_ROW_HEIGHT), Brush);
          end;

          Block := MakeTextBlock(Items[I], IfThen(Sel, $FFFFFFFF, TOPAZ_COLOR_TEXT),
            tpStart, tpCenter);
          ACanvas.DrawText(Block, TTopazUIRect.Bounds(8, Y, W - 16, LISTBOX_ROW_HEIGHT));
        end;

        ACanvas.Restore;
      end;
      ckTabView: begin
        Cur := BW;
        ACanvas.DrawLine(0, TABVIEW_HEADER_HEIGHT - 0.5, W, TABVIEW_HEADER_HEIGHT - 0.5, TOPAZ_COLOR_BORDER,
          1);

        for I := 0 to High(Items) do begin
          Block := MakeTextBlock(Items[I], IfThen(I = SelectedIndex, TOPAZ_COLOR_ACCENT, TOPAZ_COLOR_TEXT),
            tpCenter, tpCenter);
          Track := TopazUIMeasureText(Block, 0).X + 24;
          if Options.Active and (Length(Text.Parts) > 0) then
            Block.Parts[0].Font := Text.Parts[0].Font;
          ACanvas.DrawText(Block, TTopazUIRect.Bounds(Cur, 0, Track, TABVIEW_HEADER_HEIGHT - 2));

          if I = SelectedIndex then
            ACanvas.DrawLine(Cur, TABVIEW_HEADER_HEIGHT - 1.5, Cur + Track, TABVIEW_HEADER_HEIGHT - 1.5,
              TOPAZ_COLOR_ACCENT, 3);

          Cur += Track;
        end;
      end;
    end;

    if Options.Active and (Control <> ckSeparator) and (Kind <> ekNative) then
      PaintElementEdges(AElement, ACanvas, W, H);
  end;
end;

{ The last child that hides everything changed: what lies under its opaque part need not be painted. }
function FirstUncovered(const AKids: TTopazUIElements; const ADirty: TTopazUIRect): SizeInt;
var
  I: SizeInt;
  E: PTopazUIElement;
begin
  if (ADirty.Width > 0) and (ADirty.Height > 0) then
    for I := High(AKids) downto 1 do begin
      E := AKids[I];
      if (E^.Properties.OpaqueInsets.Left <= 0) or not E^.Properties.Visible or
        (E^.Properties.Style.Display = udNone) or (E^.Properties.Style.Opacity < 1) then
          continue;
      with E^.Properties.OpaqueInsets do
        if (ADirty.Left >= E^.Base.Box.Left + Left) and (ADirty.Top >= E^.Base.Box.Top + Top) and
          (ADirty.Right <= E^.Base.Box.Left + E^.Base.Box.Width - Right) and
          (ADirty.Bottom <= E^.Base.Box.Top + E^.Base.Box.Height - Bottom) then
            exit(I);
    end;
  Result := 0;
end;

{$IFDEF Windows}
function Win32ShouldReplay(AElement: PTopazUIElement): Boolean; forward;
procedure Win32DrawReplay(AElement: PTopazUIElement; var ACanvas: TTopazUIElementCanvas); forward;
{$ENDIF}

procedure TTopazUIElement.Paint(var ACanvas: TTopazUIElementCanvas;
  const ADirty: TTopazUIRect);
var
  Ev: TTopazUIEvent;
  Kids: TTopazUIElements;
  I, Idx: SizeInt;
  Clip: Boolean;
  Handled: Boolean;
  Brush: TTopazUIElementShapeBrush;
  ChildDirty, ChildBounds: TTopazUIRect;
  PaintSelf: Boolean;
  Under: Boolean;
  Replayed: Boolean;
begin
  if not Properties.Visible or (Properties.Style.Display = udNone) then
    exit;

  {$IFDEF Windows}
  PaintSelf := (ADirty.Width > 0) and (ADirty.Height > 0) and
    ADirty.Intersects(TTopazUIRect.Bounds(-2, -2, Base.Box.Width + 4,
      Base.Box.Height + 4));
  {$ELSE}
  PaintSelf := True;
  {$ENDIF}

  Canvas := ACanvas;
  Canvas.Width := Base.Box.Width;
  Canvas.Height := Base.Box.Height;
  Canvas.Active := True;
  Canvas.HasDirtyRect := True;
  Canvas.DirtyRect := ADirty;

  Replayed := False;
  {$IFDEF Windows}
  if PaintSelf and Properties.CustomPaint and (Properties.Kind <> ekNative) and Base.Handlers.Has('paint') then
    Replayed := Win32ShouldReplay(@Self);
  {$ENDIF}

  if not Replayed and Properties.CustomPaint and Base.Handlers.Has('resized') and
    ((FSizedWidth <> Round(Base.Box.Width)) or (FSizedHeight <> Round(Base.Box.Height))) then begin
    FSizedWidth := Round(Base.Box.Width);
    FSizedHeight := Round(Base.Box.Height);
    Ev := TTopazUIEvent.Create(uieResized, @Self);
    Ev.Dimensions := Point(FSizedWidth, FSizedHeight);
    FSizingInPaint := (ADirty.Left <= 0) and (ADirty.Top <= 0) and
      (ADirty.Right >= Base.Box.Width) and (ADirty.Bottom >= Base.Box.Height);
    try
      Base.Handlers.Fire('resized', @Ev);
    finally
      FSizingInPaint := False;
    end;
  end;

  Canvas.Save;

  if Properties.Style.Opacity < 1 then
    Canvas.SetOpacity(Properties.Style.Opacity);

  if Base.Handlers.Has('beforepaint') then begin
    Ev := TTopazUIEvent.Create(uieBeforePaint, @Self);
    Ev.DirtyRect := ADirty;
    Base.Handlers.Fire('beforepaint', @Ev);
  end;

  if PaintSelf and (Properties.Style.ShadowColor <> 0) then
    PaintElementShadow(@Self, Canvas);

  Under := PaintSelf and Properties.CustomPaint and (Properties.Kind <> ekNative) and Base.Handlers.Has('paint');
  if Under then
    PaintDefault(@Self, Canvas);

  Canvas.SurfaceGiven := Under and Properties.OwnSurface;
  Canvas.FrameGiven := Under and Properties.OwnFrame;
  Canvas.RadiusGiven := Under and Properties.OwnRadius;
  Canvas.GivenRadius := Properties.Style.Shape.Radius;

  Canvas.OwnFontName := Properties.OwnFontName;
  Canvas.OwnFontSize := Properties.OwnFontSize;
  Canvas.OwnFontWeight := Properties.OwnFontWeight;
  Canvas.OwnFontItalic := Properties.OwnFontItalic;

  Handled := not PaintSelf;
  {$IFDEF Windows}
  if Replayed then begin
    Win32DrawReplay(@Self, Canvas);
    Handled := True;
  end else
  {$ENDIF}
  if PaintSelf and Base.Handlers.Has('paint') then begin
    Ev := TTopazUIEvent.Create(uiePaint, @Self);
    Ev.DirtyRect := ADirty;
    Canvas.Save;
    try
      if Canvas.RadiusGiven then
        Canvas.ClipRoundRect(TTopazUIRect.Bounds(0, 0, Base.Box.Width, Base.Box.Height),
          Canvas.GivenRadius)
      else
        Canvas.ClipRect(TTopazUIRect.Bounds(0, 0, Base.Box.Width, Base.Box.Height));
      Handled := Base.Handlers.Fire('paint', @Ev);
    finally
      Canvas.Restore;
    end;
    {$IFDEF Windows}
    if Properties.CustomPaint then
      FShot := AbsoluteBounds;
    {$ENDIF}
  end;

  if not Handled and not Under and (Properties.Kind <> ekNative) then
    PaintDefault(@Self, Canvas);
  {$IFDEF Windows}
  if not Handled and (Properties.Kind = ekNative) and Properties.Container and
    not IsTransparentBrush(Properties.Style.Shape.Fill) then begin
    if Properties.Control = ckTabView then
      Canvas.FillRect(TTopazUIRect.Create(Base.Box.Padding.Left, Base.Box.Padding.Top,
        Math.Max(Base.Box.Padding.Left, Base.Box.Width - Base.Box.Padding.Right),
        Math.Max(Base.Box.Padding.Top, Base.Box.Height - Base.Box.Padding.Bottom)),
        Properties.Style.Shape.Fill)
    else
      Canvas.FillRect(TTopazUIRect.Bounds(0, 0, Base.Box.Width, Base.Box.Height),
        Properties.Style.Shape.Fill);
  end;
  {$ENDIF}

  Clip := Properties.Style.Overflow <> ovVisible;
  Canvas.Save;

  if Clip then
    Canvas.ClipRoundRect(TTopazUIRect.Bounds(0, 0, Base.Box.Width, Base.Box.Height),
      Properties.Style.Shape.Radius);
  if (Properties.Control = ckGroupBox) and (ElemText(@Self) <> '') then
    Canvas.ClipRect(TTopazUIRect.Create(0, InsetTop(@Self),
      Base.Box.Width, Math.Max(InsetTop(@Self), Base.Box.Height)));

  if Properties.Style.Overflow = ovScroll then
    Canvas.Translate(-Properties.ScrollX, -Properties.ScrollY);

  ChildDirty := ADirty;
  if Clip then
    ChildDirty := TTopazUIRect.Create(Math.Max(0, ChildDirty.Left),
      Math.Max(0, ChildDirty.Top), Math.Min(Base.Box.Width, ChildDirty.Right),
      Math.Min(Base.Box.Height, ChildDirty.Bottom));
  if (Properties.Control = ckGroupBox) and (ElemText(@Self) <> '') then
    ChildDirty.Top := Math.Max(ChildDirty.Top, InsetTop(@Self));
  if Properties.Style.Overflow = ovScroll then begin
    ChildDirty.Left += Properties.ScrollX;
    ChildDirty.Right += Properties.ScrollX;
    ChildDirty.Top += Properties.ScrollY;
    ChildDirty.Bottom += Properties.ScrollY;
  end;

  Kids := SortedChildren(@Self);

  for I := FirstUncovered(Kids, ChildDirty) to High(Kids) do begin
    if (Kids[I]^.Properties.Kind = ekNative) and (Kids[I]^.Base.Handle <> 0) and
      not Kids[I]^.Properties.Container then
      continue;
    Idx := -1;
    if (Properties.Control = ckTabView) and
      (Properties.SelectedIndex >= 0) and (Properties.SelectedIndex < Length(Children)) and
      (Kids[I] = Children[Properties.SelectedIndex]) then
      Idx := Properties.SelectedIndex;
    if
      {$IFDEF DARWIN}
      ((Properties.Control = ckTabView) and (Base.Handle <> 0)) or
      {$ENDIF}
      not IsLaidOut(@Self, Kids[I], Idx) then
        continue;

    ChildBounds := TTopazUIRect.Bounds(Kids[I]^.Base.Box.Left,
      Kids[I]^.Base.Box.Top, Kids[I]^.Base.Box.Width, Kids[I]^.Base.Box.Height);
    if (ChildDirty.Width <= 0) or (ChildDirty.Height <= 0) or
      not ChildDirty.Intersects(ChildBounds) then begin
      if Kids[I]^.Properties.Style.Overflow <> ovVisible then
        continue;
      if (Length(Kids[I]^.Children) = 0) and
        (Kids[I]^.Properties.Control in [ckLabel, ckImage, ckSeparator, ckSwitch]) and
        not Kids[I]^.Base.Handlers.Has('beforepaint') and
        not Kids[I]^.Base.Handlers.Has('paint') and
        not Kids[I]^.Base.Handlers.Has('afterpaint') then
        continue;
    end;

    Canvas.Save;
    Canvas.Translate(Kids[I]^.Base.Box.Left, Kids[I]^.Base.Box.Top);
    Kids[I]^.Paint(Canvas, TTopazUIRect.Bounds(ChildDirty.Left - Kids[I]^.Base.Box.Left,
      ChildDirty.Top - Kids[I]^.Base.Box.Top, ChildDirty.Width, ChildDirty.Height));
    Canvas.Restore;
  end;

  Canvas.Restore;

  if Base.Handlers.Has('afterpaint') then begin
    Ev := TTopazUIEvent.Create(uieAfterPaint, @Self);
    Ev.DirtyRect := ADirty;
    Base.Handlers.Fire('afterpaint', @Ev);
  end;

  Canvas.Restore;
  Canvas.Active := False;
end;

{ TTopazUIElementFactory }

class function TTopazUIElementFactory.New(AControl: TTopazUIControlKind;
  const AText: UnicodeString): PTopazUIElement;
begin
  System.New(Result);
  Result^.Init(AControl);
  Result^.FFactoryOwned := True;
  Result^.FFactoryNext := FirstFactoryElement;

  if Assigned(FirstFactoryElement) then
    FirstFactoryElement^.FFactoryPrevious := Result;
  FirstFactoryElement := Result;

  if AText <> '' then begin
    Result^.Properties.Text.Init;
    Result^.SetText(AText);
  end;
end;

class procedure TTopazUIElementFactory.FreeDetached;
var
  Element: PTopazUIElement;
begin
  AbandonedElements := nil;
  AbandonedCount := 0;
  Element := FirstFactoryElement;
  while Assigned(Element) do begin
    if (Element^.ParentType = eptNone) and not Assigned(Element^.Window) then begin
      Element^.Done;
      Dispose(Element);
      Element := FirstFactoryElement;
    end else
      Element := Element^.FFactoryNext;
  end;
end;

procedure ReleaseOwnedChildren(AElement: PTopazUIElement);
var
  I: SizeInt;
  Child: PTopazUIElement;
begin
  for I := High(AElement^.Children) downto 0 do begin
    Child := AElement^.Children[I];
    if Assigned(Child^.OwnerGone) then
      AElement^.RemoveChild(Child, False)
    else begin
      ReleaseOwnedChildren(Child);
      if Child^.FAbandoned then begin
        AElement^.RemoveChild(Child, False);
        Child^.Done;
        Dispose(Child);
      end;
    end;
  end;
end;

class procedure TTopazUIElementFactory.Abandon(AElement: PTopazUIElement);
begin
  AElement^.Owner := nil;
  AElement^.OwnerGone := nil;
  AElement^.FAbandoned := True;

  if (AElement^.ParentType <> eptNone) or Assigned(AElement^.Window) then
    exit;

  if AbandonedCount = Length(AbandonedElements) then
    SetLength(AbandonedElements, AbandonedCount * 2 + 16);
  AbandonedElements[AbandonedCount] := AElement;
  Inc(AbandonedCount);
end;

class procedure TTopazUIElementFactory.Collect;
var
  Element: PTopazUIElement;
begin
  while AbandonedCount > 0 do begin
    Dec(AbandonedCount);
    Element := AbandonedElements[AbandonedCount];
    if (Element^.ParentType <> eptNone) or Assigned(Element^.Window) then
      continue;
    ReleaseOwnedChildren(Element);
    Element^.Done;
    Dispose(Element);
  end;
end;

class function TTopazUIElementFactory.NewContainer: PTopazUIElement;
begin
  Result := New(ckContainer);
end;

class function TTopazUIElementFactory.NewLabel(const AText: UnicodeString
  ): PTopazUIElement;
begin
  Result := New(ckLabel, AText);
end;

class function TTopazUIElementFactory.NewButton(const AText: UnicodeString
  ): PTopazUIElement;
begin
  Result := New(ckButton, AText);
end;

class function TTopazUIElementFactory.NewCheckbox(const AText: UnicodeString;
  AChecked: Boolean): PTopazUIElement;
begin
  Result := New(ckCheckbox, AText);
  Result^.Properties.Checked := AChecked;
end;

class function TTopazUIElementFactory.NewRadio(const AText,
  AGroup: UnicodeString): PTopazUIElement;
begin
  Result := New(ckRadio, AText);
  Result^.Properties.Group := AGroup;
end;

class function TTopazUIElementFactory.NewTextbox(const AText: UnicodeString
  ): PTopazUIElement;
begin
  Result := New(ckTextbox, AText);
end;

class function TTopazUIElementFactory.NewCombobox(
  const AItems: array of UnicodeString): PTopazUIElement;
var
  I: SizeInt;
begin
  Result := New(ckCombobox);
  SetLength(Result^.Properties.Items, Length(AItems));

  for I := 0 to High(AItems) do
    Result^.Properties.Items[I] := AItems[I];

  if Length(AItems) > 0 then
    Result^.Properties.SelectedIndex := 0;
end;

class function TTopazUIElementFactory.NewListBox(
  const AItems: array of UnicodeString): PTopazUIElement;
var
  I: SizeInt;
begin
  Result := New(ckListBox);
  SetLength(Result^.Properties.Items, Length(AItems));

  for I := 0 to High(AItems) do
    Result^.Properties.Items[I] := AItems[I];
end;

class function TTopazUIElementFactory.NewSlider(AMin, AMax, AValue: Double
  ): PTopazUIElement;
begin
  Result := New(ckSlider);
  Result^.Properties.Min := AMin;
  Result^.Properties.Max := AMax;
  Result^.Properties.Value := AValue;
end;

class function TTopazUIElementFactory.NewProgress(AMin, AMax, AValue: Double
  ): PTopazUIElement;
begin
  Result := New(ckProgress);
  Result^.Properties.Min := AMin;
  Result^.Properties.Max := AMax;
  Result^.Properties.Value := AValue;
end;

class function TTopazUIElementFactory.NewSwitch(AChecked: Boolean
  ): PTopazUIElement;
begin
  Result := New(ckSwitch);
  Result^.Properties.Checked := AChecked;
end;

class function TTopazUIElementFactory.NewImage(AImage: Pointer
  ): PTopazUIElement;
begin
  Result := New(ckImage);
  Result^.Properties.Image := AImage;
end;

class function TTopazUIElementFactory.NewScrollView: PTopazUIElement;
begin
  Result := New(ckScrollView);
end;

class function TTopazUIElementFactory.NewTabView(
  const ATabs: array of UnicodeString): PTopazUIElement;
var
  I: SizeInt;
begin
  Result := New(ckTabView);
  SetLength(Result^.Properties.Items, Length(ATabs));

  for I := 0 to High(ATabs) do
    Result^.Properties.Items[I] := ATabs[I];
end;

class function TTopazUIElementFactory.NewSeparator: PTopazUIElement;
begin
  Result := New(ckSeparator);
end;

class function TTopazUIElementFactory.NewGroupBox(const ATitle: UnicodeString
  ): PTopazUIElement;
begin
  Result := New(ckGroupBox, ATitle);
end;

procedure AddPathCommand(var ACanvas: TTopazUIElementCanvas; AKind: TTopazUICanvasPathKind;
  AX1, AY1, AX2, AY2, AX3, AY3: Double);
var
  Cmd: TTopazUICanvasPathCommand;
begin
  Cmd.Kind := AKind;
  Cmd.X1 := AX1;
  Cmd.Y1 := AY1;
  Cmd.X2 := AX2;
  Cmd.Y2 := AY2;
  Cmd.X3 := AX3;
  Cmd.Y3 := AY3;
  Insert(Cmd, ACanvas.Path, Length(ACanvas.Path));
end;

{ TTopazUIElementCanvas }

procedure TTopazUIElementCanvas.BeginPath;
begin
  Path := nil;
  PathX := 0;
  PathY := 0;
end;

procedure TTopazUIElementCanvas.MoveTo(AX, AY: Double);
begin
  AddPathCommand(Self, cpMove, AX, AY, 0, 0, 0, 0);
  PathX := AX;
  PathY := AY;
end;

procedure TTopazUIElementCanvas.LineTo(AX, AY: Double);
begin
  if Length(Path) = 0 then
    MoveTo(AX, AY)
  else
    AddPathCommand(Self, cpLine, AX, AY, 0, 0, 0, 0);

  PathX := AX;
  PathY := AY;
end;

procedure TTopazUIElementCanvas.QuadTo(ACX, ACY, AX, AY: Double);
begin
  if Length(Path) = 0 then
    MoveTo(ACX, ACY);

  AddPathCommand(Self, cpQuad, ACX, ACY, AX, AY, 0, 0);
  PathX := AX;
  PathY := AY;
end;

procedure TTopazUIElementCanvas.CurveTo(AC1X, AC1Y, AC2X, AC2Y, AX, AY: Double);
begin
  if Length(Path) = 0 then
    MoveTo(AC1X, AC1Y);

  AddPathCommand(Self, cpCubic, AC1X, AC1Y, AC2X, AC2Y, AX, AY);
  PathX := AX;
  PathY := AY;
end;

procedure TTopazUIElementCanvas.ArcTo(ACX, ACY, ARadius, AStartRad, AEndRad: Double);
var
  Sweep, Delta, K, A, SX, SY, EX, EY: Double;
  N, I: Integer;
begin
  Sweep := AEndRad - AStartRad;
  N := Math.Max(1, Ceil(Abs(Sweep) / (Pi / 2)));
  Delta := Sweep / N;
  K := 4 / 3 * Tan(Delta / 4);
  A := AStartRad;
  SX := ACX + ARadius * Cos(A);
  SY := ACY + ARadius * Sin(A);

  if Length(Path) = 0 then
    MoveTo(SX, SY)
  else
    LineTo(SX, SY);

  for I := 1 to N do begin
    EX := ACX + ARadius * Cos(A + Delta);
    EY := ACY + ARadius * Sin(A + Delta);
    CurveTo(
      SX - K * ARadius * Sin(A), SY + K * ARadius * Cos(A),
      EX + K * ARadius * Sin(A + Delta), EY - K * ARadius * Cos(A + Delta),
      EX, EY
    );
    SX := EX;
    SY := EY;
    A += Delta;
  end;
end;

procedure TTopazUIElementCanvas.ClosePath;
begin
  AddPathCommand(Self, cpClose, 0, 0, 0, 0, 0, 0);
end;

function CanvasPathBounds(const ACanvas: TTopazUIElementCanvas): TTopazUIRect;
var
  I: SizeInt;
  MinX, MinY, MaxX, MaxY: Double;

  procedure Add(AX, AY: Double);
  begin
    MinX := Math.Min(MinX, AX);
    MinY := Math.Min(MinY, AY);
    MaxX := Math.Max(MaxX, AX);
    MaxY := Math.Max(MaxY, AY);
  end;

begin
  MinX := MaxDouble;
  MinY := MaxDouble;
  MaxX := -MaxDouble;
  MaxY := -MaxDouble;

  for I := 0 to High(ACanvas.Path) do
    with ACanvas.Path[I] do
      case Kind of
        cpMove, cpLine:
          Add(X1, Y1);
        cpQuad: begin
          Add(X1, Y1);
          Add(X2, Y2);
        end;
        cpCubic: begin
          Add(X1, Y1);
          Add(X2, Y2);
          Add(X3, Y3);
        end;
      end;

  if MinX > MaxX then
    Result := TTopazUIRect.Bounds(0, 0, 0, 0)
  else
    Result := TTopazUIRect.Bounds(MinX, MinY, MaxX - MinX, MaxY - MinY);
end;

{ TTopazUIWindow }

procedure TTopazUIWindow.InitElements(ASelf: PTopazUIWindow);
begin
  ElementUpdateDepth := 0;
  LayoutRequested := False;
  ZoomInset := 0;
  TitlebarSpan := 0;
  TitlebarCaption := False;
  TitlebarRight := 0;
  CaptionAreas := nil;
  OwnCaptionButtons := False;
  MaxButtonLeft := 0;
  MaxButtonRight := 0;
  Topmost := False;
  IconImage := nil;
  IconHandle := nil;
  Elements := nil;
  FocusedElement := nil;
  HoverElement := nil;
  PressedElement := nil;
  DragSource := nil;
  DragTarget := nil;
  DragActive := False;
  DragAccepted := False;
  DragOriginX := 0;
  DragOriginY := 0;
  ContextMenu := nil;
  MainMenu.Init(ASelf);
end;

procedure TTopazUIWindow.DoneElements;
var
  i: SizeInt;
  Old: TTopazUIElements;
begin
  SetIconImage(nil);
  Old := Elements;
  Elements := nil;
  FocusedElement := nil;
  HoverElement := nil;
  PressedElement := nil;
  SetContextMenu(nil);

  for i := 0 to High(Old) do begin
    Old[i]^.Done;
    Dispose(Old[i]);
  end;

  MainMenu.Done;
end;

procedure TTopazUIWindow.AddElement(AElement: PTopazUIElement);
begin
  if not Assigned(AElement) then
    exit;

  AElement^.ParentType := eptWindow;
  AElement^.ParentWindow := @Self;
  Insert(AElement, Elements, Length(Elements));
  AElement^.Attach(@Self);
  RequestLayout(AElement);
end;

procedure TTopazUIWindow.RemoveElement(AElement: PTopazUIElement; AFree: Boolean);
var
  i: SizeInt;
begin
  for i := 0 to High(Elements) do
    if Elements[i] = AElement then begin
      AElement^.Detach;
      Delete(Elements, i, 1);
      AElement^.ParentType := eptNone;

      if AFree then begin
        AElement^.Done;
        Dispose(AElement);
      end;

      RequestLayout(nil);
      exit;
    end;
end;

procedure TTopazUIWindow.BeginUpdate;
begin
  Inc(ElementUpdateDepth);
end;

procedure TTopazUIWindow.EndUpdate;
begin
  if ElementUpdateDepth = 0 then
    raise EInvalidOperation.Create(TopazMessage(tmEndUpdateRequiresAMatchingBeginUpdate));
  Dec(ElementUpdateDepth);
  if ElementUpdateDepth = 0 then
    LayoutElements;
end;

procedure WindowLayoutPass(AWindow: PTopazUIWindow; AGeometryOnly, AClear: Boolean);
var
  Root: TTopazUIElement;
  Client: TTopazUIRect;
  {$ifndef Windows}
  i: SizeInt;
  {$endif}
begin
  if not AWindow^.Base.Initialized or (AWindow^.ElementUpdateDepth > 0) then
    exit;
  if not AGeometryOnly then
    AWindow^.LayoutRequested := False;

  Client := WindowClientRect(AWindow);

  {$ifdef Windows}
  if not AGeometryOnly then
    Win32PrepareTabLayout(AWindow);
  {$endif}
  Root.Init(ckContainer);
  Root.Children := AWindow^.Elements;
  Root.Base.Box.Width := Round(Client.Width);
  Root.Base.Box.Height := Round(Client.Height);
  Root.Base.Box.Padding.Top := AWindow^.ZoomInset;
  Root.Properties.Style.Display := udBlock;
  if AClear then
    ClearLayoutMeasurements(@Root);
  LayoutNode(@Root, Client.Width, Client.Height, False);

  {$ifdef Windows}
  Win32SyncNativeLayout(AWindow, False, AGeometryOnly);
  {$else}
  for i := 0 to High(AWindow^.Elements) do
    SyncNativeTree(AWindow^.Elements[i]);
  {$endif}

  Root.Children := nil;
  AWindow^.InvalidateElements;
end;

procedure TTopazUIWindow.LayoutElements(AGeometryOnly: Boolean);
begin
  WindowLayoutPass(@Self, AGeometryOnly, not AGeometryOnly);
end;

procedure TTopazUIWindow.RequestLayout(AElement: PTopazUIElement);
var
  Cur: PTopazUIElement;
  I: SizeInt;
begin
  if Assigned(AElement) then begin
    Cur := AElement;
    while Assigned(Cur) do begin
      Cur^.FLayoutValid := False;
      Cur^.FMaxContentWidthValid := False;
      if Cur^.ParentType = eptElement then
        Cur := Cur^.ParentElement
      else
        Cur := nil;
    end;
  end else
    for I := 0 to High(Elements) do begin
      Elements[I]^.FLayoutValid := False;
      Elements[I]^.FMaxContentWidthValid := False;
    end;

  if not Base.Initialized or LayoutRequested then
    exit;
  LayoutRequested := True;
  if ElementUpdateDepth > 0 then
    exit;
  PlatformElementsChanged(@Self);
end;

procedure TTopazUIWindow.FlushLayout;
begin
  if LayoutRequested and (ElementUpdateDepth = 0) then
    WindowLayoutPass(@Self, False, False);
end;

procedure TTopazUIWindow.InvalidateElements;
begin
  PlatformElementsChanged(@Self);
end;

procedure TTopazUIWindow.DispatchAnimationFrame;
var
  I: SizeInt;

  procedure Walk(AElement: PTopazUIElement);
  var
    J: SizeInt;
    Ev: TTopazUIEvent;
  begin
    if not Assigned(AElement) then
      exit;
    if AElement^.Properties.FrameRequested and AElement^.Base.Handlers.Has('animationframe') then begin
      AElement^.Properties.FrameRequested := False;
      Ev := TTopazUIEvent.Create(uieAnimationFrame, AElement);
      AElement^.Dispatch(@Ev);
    end;
    for J := 0 to High(AElement^.Children) do
      Walk(AElement^.Children[J]);
  end;
begin
  for I := 0 to High(Elements) do
    Walk(Elements[I]);
end;

function TTopazUIWindow.HitTestElements(AX, AY: Double): PTopazUIElement;
var
  Client: TTopazUIRect;
  i: SizeInt;
  Root: TTopazUIElement;
  Kids: TTopazUIElements;
begin
  Result := nil;
  Client := WindowClientRect(@Self);
  Root.Init(ckContainer);
  Root.Children := Elements;
  Root.Base.Box.Width := Round(Client.Width);
  Root.Base.Box.Height := Round(Client.Height);
  Kids := SortedChildren(@Root);

  for i := High(Kids) downto 0 do begin
    Result := Kids[i]^.HitTest(AX - Client.Left - Kids[i]^.Base.Box.Left,
      AY - Client.Top - Kids[i]^.Base.Box.Top);
    if Assigned(Result) then
      break;
  end;

  Root.Children := nil;
end;

procedure TTopazUIWindow.FocusElement(AElement: PTopazUIElement);
var
  Ev: TTopazUIEvent;
  Old: PTopazUIElement;
begin
  if AElement = FocusedElement then
    exit;

  Old := FocusedElement;
  FocusedElement := AElement;

  if Assigned(Old) then begin
    Old^.Properties.Focused := False;
    Ev := TTopazUIEvent.Create(uieBlur, Old);
    Old^.Dispatch(@Ev);
    Old^.Invalidate;
  end;

  if Assigned(AElement) then begin
    AElement^.Properties.Focused := True;
    if AElement^.Properties.Kind = ekNative then
      NativeFocus(AElement);
    Ev := TTopazUIEvent.Create(uieFocus, AElement);
    AElement^.Dispatch(@Ev);
    AElement^.Invalidate;
  end;
end;

procedure TTopazUIWindow.FocusNext(AReverse: Boolean);
var
  List: TTopazUIElements = nil;
  i, Cur: SizeInt;

  procedure Collect(E: PTopazUIElement);
  var
    k: SizeInt;
  begin
    if not E^.Properties.Visible or (E^.Properties.Style.Display = udNone) or
      not E^.Properties.Enabled then
        exit;

    if E^.Properties.Focusable then
      Insert(E, List, Length(List));

    for k := 0 to High(E^.Children) do
      Collect(E^.Children[k]);
  end;

begin
  for i := 0 to High(Elements) do
    Collect(Elements[i]);

  if Length(List) = 0 then
    exit;

  Cur := -1;
  for i := 0 to High(List) do
    if List[i] = FocusedElement then
      Cur := i;

  if AReverse then
    Cur := (Cur - 1 + Length(List)) mod Length(List)
  else
    Cur := (Cur + 1) mod Length(List);

  FocusElement(List[Cur]);
end;

procedure TTopazUIWindow.SetContextMenu(AMenu: PTopazUIContextMenu);
var
  OldMenu: PTopazUIContextMenu;
begin
  if ContextMenu = AMenu then
    exit;

  OldMenu := ContextMenu;
  ContextMenu := AMenu;

  if Assigned(ContextMenu) then
    ContextMenu^.AddReference;

  if Assigned(OldMenu) then
    OldMenu^.ReleaseReference;
end;

function ScrollableAncestor(E: PTopazUIElement; ADeltaX, ADeltaY: Double): PTopazUIElement;
var
  MaxX, MaxY: Double;
begin
  Result := E;

  while Assigned(Result) do begin
    if (Result^.Properties.Style.Overflow = ovScroll) or
      (Result^.Properties.Control = ckListBox) then begin
      MaxX := Math.Max(0, Result^.Properties.ContentWidth - Result^.Base.Box.Width);
      if Result^.Properties.Control = ckListBox then
        MaxY := Math.Max(0, Length(Result^.Properties.Items) * LISTBOX_ROW_HEIGHT + 4 -
          Result^.Base.Box.Height)
      else
        MaxY := Math.Max(0, Result^.Properties.ContentHeight - Result^.Base.Box.Height);
      if ((ADeltaY < 0) and (Result^.Properties.ScrollY < MaxY)) or
        ((ADeltaY > 0) and (Result^.Properties.ScrollY > 0)) or
        ((ADeltaX < 0) and (Result^.Properties.ScrollX < MaxX)) or
        ((ADeltaX > 0) and (Result^.Properties.ScrollX > 0)) then
        exit;
    end;

    if Result^.ParentType = eptElement then
      Result := Result^.ParentElement
    else
      Result := nil;
  end;
end;

procedure DefaultClick(AElement: PTopazUIElement; AEvent: PTopazUIEvent);
var
  O: TPointF;
  LX, LY, Cur, Track: Double;
  Idx, I: SizeInt;
  Ev: TTopazUIEvent;
begin
  O := AElement^.AbsoluteOrigin;
  LX := AEvent^.LocalPosition.X - O.X;
  LY := AEvent^.LocalPosition.Y - O.Y;

  with AElement^.Properties do
    case Control of
      ckSwitch:
        if not (Options.Active and Options.ReadOnly) then begin
        Checked := not Checked;
        Ev := TTopazUIEvent.Create(uieChange, AElement);
        AElement^.Dispatch(@Ev);
        AElement^.Invalidate;
      end;

      ckListBox: begin
        Idx := Trunc((LY - 2 + ScrollY) / LISTBOX_ROW_HEIGHT);
        if (Idx >= 0) and (Idx <= High(Items)) and (Idx <> SelectedIndex) then begin
          SelectedIndex := Idx;
          Ev := TTopazUIEvent.Create(uieSelect, AElement);
          AElement^.Dispatch(@Ev);
          Ev := TTopazUIEvent.Create(uieChange, AElement);
          AElement^.Dispatch(@Ev);
          AElement^.Invalidate;
        end;
      end;

      ckTabView:
        if LY < TABVIEW_HEADER_HEIGHT then begin
          Cur := InsetLeft(AElement);
          for I := 0 to High(Items) do begin
            Track := TopazUIMeasureText(MakeTextBlock(Items[I], 0, tpCenter, tpCenter), 0).X + 24;
            if (LX >= Cur) and (LX < Cur + Track) then begin
              if SelectedIndex <> I then begin
                SelectedIndex := I;
                Ev := TTopazUIEvent.Create(uieSelect, AElement);
                AElement^.Dispatch(@Ev);
                if Assigned(AElement^.Window) then
                  AElement^.Window^.RequestLayout(AElement);
              end;
              break;
            end;
            Cur += Track;
          end;
        end;
    end;
end;

procedure HoverChanged(E: PTopazUIElement; AScrollbarHovered: Boolean);
begin
  if not AScrollbarHovered and not E^.Base.Handlers.Has('paint') and
    not E^.Base.Handlers.Has('beforepaint') and
    not E^.Base.Handlers.Has('afterpaint') and
    not E^.Base.Handlers.Has('mouseenter') and
    not E^.Base.Handlers.Has('mouseleave') then
    exit;
  if (E^.Properties.Kind = ekNative) and not AScrollbarHovered then
    E^.Invalidate
  else
    E^.InvalidatePaint;
end;

function TTopazUIWindow.RouteEvent(AEvent: PTopazUIEvent): Boolean;
var
  Hit, Old, Scroll: PTopazUIElement;
  Ev: TTopazUIEvent;
  Menu: PTopazUIContextMenu;
  Cur: PTopazUIElement;
  MaxScroll: Double;
  Origin: TPointF;
  Track, Thumb: TTopazUIRect;
  Coordinate, Travel, Extent, NewOffset, ArrowSize: Double;
  Axis: Integer;

  procedure DragScrollBar(E: PTopazUIElement);
  var
    DragAxis: Integer;
    ScrollEvent: TTopazUIEvent;
  begin
    DragAxis := E^.Properties.ScrollDragAxis;
    E^.Properties.ScrollAnimating := False;
    Origin := E^.AbsoluteOrigin;
    if not ElementScrollBar(E, DragAxis = 1, Track, Thumb) then
      exit;
    if DragAxis = 1 then begin
      Coordinate := AEvent^.LocalPosition.Y - Origin.Y;
      ArrowSize := Math.Min(Track.Width, Track.Height / 2);
      Travel := Track.Height - ArrowSize * 2 - Thumb.Height;
      Extent := E^.Properties.ContentHeight - E^.Base.Box.Height;
    end else begin
      Coordinate := AEvent^.LocalPosition.X - Origin.X;
      ArrowSize := Math.Min(Track.Height, Track.Width / 2);
      Travel := Track.Width - ArrowSize * 2 - Thumb.Width;
      Extent := E^.Properties.ContentWidth - E^.Base.Box.Width;
    end;
    if Travel <= 0 then
      exit;
    NewOffset := Math.Max(0, Math.Min(Extent,
      (Coordinate - ArrowSize - E^.Properties.ScrollDragOffset) * Extent / Travel));
    if DragAxis = 1 then begin
      if E^.Properties.ScrollY = NewOffset then
        exit;
      E^.Properties.ScrollY := NewOffset;
    end else begin
      if E^.Properties.ScrollX = NewOffset then
        exit;
      E^.Properties.ScrollX := NewOffset;
    end;
    RefreshScrolledElement(E);
    ScrollEvent := TTopazUIEvent.Create(uieScroll, E);
    E^.Dispatch(@ScrollEvent);
  end;
begin
  Result := False;
  FlushLayout;
  Hit := HitTestElements(AEvent^.LocalPosition.X, AEvent^.LocalPosition.Y);

  if (AEvent^.&Type = uieMouseDown) and (AEvent^.MouseButtons and 1 <> 0) then begin
    DragSource := nil;
    DragActive := False;
    Cur := Hit;
    while Assigned(Cur) do begin
      if Cur^.Properties.Draggable then begin
        DragSource := Cur;
        DragOriginX := AEvent^.LocalPosition.X;
        DragOriginY := AEvent^.LocalPosition.Y;
        break;
      end;
      if Cur^.ParentType = eptElement then
        Cur := Cur^.ParentElement
      else
        Cur := nil;
    end;
  end;

  if Assigned(DragSource) then
    case AEvent^.&Type of
      uieMouseMove:
        if AEvent^.MouseButtons and 1 <> 0 then begin
          if not DragActive and
            ((Math.Max(AEvent^.LocalPosition.X - DragOriginX, DragOriginX - AEvent^.LocalPosition.X) > 4) or
             (Math.Max(AEvent^.LocalPosition.Y - DragOriginY,
             DragOriginY - AEvent^.LocalPosition.Y) > 4)) then begin
            DragActive := True;
            DragTarget := nil;
            DragAccepted := False;
            Ev := TTopazUIEvent.Create(uieDragStart, DragSource);
            Ev.LocalPosition := AEvent^.LocalPosition;
            Ev.Text := DragSource^.Properties.DragData;
            DragSource^.Dispatch(@Ev);
            if Assigned(PressedElement) then begin
              PressedElement^.Properties.Pressed := False;
              PressedElement^.Invalidate;
              PressedElement := nil;
            end;
          end;
          if DragActive then begin
            Cur := Hit;
            while Assigned(Cur) do begin
              if Cur^.Base.Handlers.Has('drop') or Cur^.Base.Handlers.Has('dragover') then
                break;
              if Cur^.ParentType = eptElement then
                Cur := Cur^.ParentElement
              else
                Cur := nil;
            end;
            if Cur <> DragTarget then begin
              if Assigned(DragTarget) then begin
                Ev := TTopazUIEvent.Create(uieDragLeave, DragTarget);
                Ev.LocalPosition := AEvent^.LocalPosition;
                Ev.Text := DragSource^.Properties.DragData;
                DragTarget^.Dispatch(@Ev);
              end;
              DragTarget := Cur;
              if Assigned(DragTarget) then begin
                Ev := TTopazUIEvent.Create(uieDragEnter, DragTarget);
                Ev.LocalPosition := AEvent^.LocalPosition;
                Ev.Text := DragSource^.Properties.DragData;
                DragTarget^.Dispatch(@Ev);
              end;
            end;
            DragAccepted := Assigned(DragTarget);
            if Assigned(DragTarget) and DragTarget^.Base.Handlers.Has('dragover') then begin
              Ev := TTopazUIEvent.Create(uieDragOver, DragTarget);
              Ev.LocalPosition := AEvent^.LocalPosition;
              Ev.Text := DragSource^.Properties.DragData;
              DragAccepted := DragTarget^.Dispatch(@Ev);
            end;
            exit(True);
          end;
        end;
      uieMouseUp: begin
        if DragActive then begin
          if Assigned(DragTarget) then begin
            Ev := TTopazUIEvent.Create(uieDragLeave, DragTarget);
            Ev.LocalPosition := AEvent^.LocalPosition;
            Ev.Text := DragSource^.Properties.DragData;
            DragTarget^.Dispatch(@Ev);
            if DragAccepted then begin
              Ev := TTopazUIEvent.Create(uieDrop, DragTarget);
              Ev.LocalPosition := AEvent^.LocalPosition;
              Ev.Text := DragSource^.Properties.DragData;
              DragTarget^.Dispatch(@Ev);
            end;
          end;
          Ev := TTopazUIEvent.Create(uieDragEnd, DragSource);
          Ev.LocalPosition := AEvent^.LocalPosition;
          Ev.Text := DragSource^.Properties.DragData;
          DragSource^.Dispatch(@Ev);
          DragSource := nil;
          DragTarget := nil;
          DragActive := False;
          DragAccepted := False;
          if Assigned(PressedElement) then begin
            PressedElement^.Properties.Pressed := False;
            PressedElement^.Invalidate;
            PressedElement := nil;
          end;
          exit(True);
        end;
        DragSource := nil;
      end;
    end;

  if Assigned(PressedElement) and (PressedElement^.Properties.ScrollDragAxis <> 0) then
    case AEvent^.&Type of
      uieMouseMove: begin
        DragScrollBar(PressedElement);
        exit(True);
      end;
      uieMouseUp: begin
        PressedElement^.Properties.ScrollDragAxis := 0;
        if Hit <> PressedElement then
          PressedElement^.Properties.ScrollHoverAxis := 0;
        PressedElement^.Invalidate;
        PressedElement := nil;
        exit(True);
      end;
    end;

  if (AEvent^.&Type = uieMouseDown) and (AEvent^.MouseButtons and 1 <> 0) and
    Assigned(Hit) then begin
    Origin := Hit^.AbsoluteOrigin;
    for Axis := 1 to 2 do
      if ElementScrollBar(Hit, Axis = 1, Track, Thumb) and
        Track.Contains(AEvent^.LocalPosition.X - Origin.X,
          AEvent^.LocalPosition.Y - Origin.Y) then begin
        if Axis = 1 then begin
          Coordinate := AEvent^.LocalPosition.Y - Origin.Y;
          Extent := Hit^.Properties.ContentHeight - Hit^.Base.Box.Height;
          NewOffset := Hit^.Properties.ScrollY;
          Travel := Track.Height;
          ArrowSize := Math.Min(Track.Width, Track.Height / 2);
        end else begin
          Coordinate := AEvent^.LocalPosition.X - Origin.X;
          Extent := Hit^.Properties.ContentWidth - Hit^.Base.Box.Width;
          NewOffset := Hit^.Properties.ScrollX;
          Travel := Track.Width;
          ArrowSize := Math.Min(Track.Height, Track.Width / 2);
        end;
        if (Coordinate < ArrowSize) or (Coordinate >= Travel - ArrowSize) then begin
          if Coordinate < ArrowSize then
            NewOffset -= 40
          else
            NewOffset += 40;
          NewOffset := Math.Max(0, Math.Min(Extent, NewOffset));
          Hit^.Properties.ScrollAnimating := False;
          if Axis = 1 then
            Hit^.Properties.ScrollY := NewOffset
          else
            Hit^.Properties.ScrollX := NewOffset;
          RefreshScrolledElement(Hit);
          Ev := TTopazUIEvent.Create(uieScroll, Hit);
          Hit^.Dispatch(@Ev);
          exit(True);
        end;
        Hit^.Properties.ScrollDragAxis := Axis;
        if Axis = 1 then begin
          Coordinate := AEvent^.LocalPosition.Y - Origin.Y;
          Hit^.Properties.ScrollDragOffset := Coordinate - Thumb.Top;
          if not Thumb.Contains(AEvent^.LocalPosition.X - Origin.X, Coordinate) then
            Hit^.Properties.ScrollDragOffset := Thumb.Height / 2;
        end else begin
          Coordinate := AEvent^.LocalPosition.X - Origin.X;
          Hit^.Properties.ScrollDragOffset := Coordinate - Thumb.Left;
          if not Thumb.Contains(Coordinate, AEvent^.LocalPosition.Y - Origin.Y) then
            Hit^.Properties.ScrollDragOffset := Thumb.Width / 2;
        end;
        PressedElement := Hit;
        PlatformAnimateScrollbar(Hit);
        Hit^.Invalidate;
        DragScrollBar(Hit);
        exit(True);
      end;
  end;

  case AEvent^.&Type of
    uieMouseMove: begin
      if Hit <> HoverElement then begin
        Old := HoverElement;
        HoverElement := Hit;

        if Assigned(Old) then begin
          Old^.Properties.Hovered := False;
          Axis := Old^.Properties.ScrollHoverAxis;
          Old^.Properties.ScrollHoverAxis := 0;
          Ev := TTopazUIEvent.Create(uieMouseLeave, Old);
          Ev.LocalPosition := AEvent^.LocalPosition;
          Old^.Dispatch(@Ev);
          HoverChanged(Old, Axis <> 0);
        end;

        if Assigned(Hit) then begin
          Hit^.Properties.Hovered := True;
          Ev := TTopazUIEvent.Create(uieMouseEnter, Hit);
          Ev.LocalPosition := AEvent^.LocalPosition;
          Hit^.Dispatch(@Ev);
          HoverChanged(Hit, False);
        end;
      end;

      if Assigned(Hit) then begin
        Axis := 0;
        Origin := Hit^.AbsoluteOrigin;
        if ElementScrollBar(Hit, True, Track, Thumb) and
          Track.Contains(AEvent^.LocalPosition.X - Origin.X,
            AEvent^.LocalPosition.Y - Origin.Y) then
          Axis := 1
        else if ElementScrollBar(Hit, False, Track, Thumb) and
          Track.Contains(AEvent^.LocalPosition.X - Origin.X,
            AEvent^.LocalPosition.Y - Origin.Y) then
          Axis := 2;
        if Hit^.Properties.ScrollHoverAxis <> Axis then begin
          Hit^.Properties.ScrollHoverAxis := Axis;
          PlatformAnimateScrollbar(Hit);
          Hit^.Invalidate;
        end;
      end;

      if Assigned(Hit) then
        Result := Hit^.Dispatch(AEvent);

      if Assigned(PressedElement) and (PressedElement <> Hit) and
        (AEvent^.MouseButtons and 1 <> 0) then
        PressedElement^.Dispatch(AEvent);
    end;

    uieMouseDown:
      if Assigned(Hit) then begin
        PressedElement := Hit;
        Hit^.Properties.Pressed := True;

        if Hit^.Properties.Focusable and Hit^.Properties.Enabled then
          FocusElement(Hit);

        Result := Hit^.Dispatch(AEvent);

        if AEvent^.MouseClicks = 2 then begin
          Ev := AEvent^;
          Ev.&Type := uieDblClick;
          Hit^.Dispatch(@Ev);
        end;

        Hit^.Invalidate;
      end else
        FocusElement(nil);

    uieMouseUp: begin
      Old := PressedElement;
      PressedElement := nil;

      if Assigned(Old) then begin
        Old^.Properties.Pressed := False;
        Old^.Invalidate;
      end;

      if Assigned(Old) and (Old <> Hit) then
        Old^.Dispatch(AEvent);

      if Assigned(Hit) then begin
        Result := Hit^.Dispatch(AEvent);

        if (Hit = Old) and (AEvent^.MouseButtons and 1 <> 0) then begin
          Ev := AEvent^;
          Ev.&Type := uieClick;
          if not Hit^.Dispatch(@Ev) then
            DefaultClick(Hit, @Ev);
          Result := True;
        end;
      end;
    end;

    uieMouseWheel:
      if Assigned(Hit) then begin
        Result := Hit^.Dispatch(AEvent);

        if not Result then begin
          Scroll := ScrollableAncestor(Hit, AEvent^.ScrollingDeltaX, AEvent^.ScrollingDeltaY);

          if Assigned(Scroll) then begin
            {$ifdef Windows}
            Win32AnimateScroll(Scroll, AEvent^.ScrollingDeltaX, AEvent^.ScrollingDeltaY);
            {$else}
            if Scroll^.Properties.Control = ckListBox then
              MaxScroll := Length(Scroll^.Properties.Items) * LISTBOX_ROW_HEIGHT + 4 - Scroll^.Base.Box.Height
            else
              MaxScroll := Scroll^.Properties.ContentHeight - Scroll^.Base.Box.Height;

            Scroll^.Properties.ScrollY := Math.Max(0, Math.Min(Math.Max(0, MaxScroll),
              Scroll^.Properties.ScrollY - AEvent^.ScrollingDeltaY));
            Scroll^.Properties.ScrollX := Math.Max(0, Math.Min(
              Math.Max(0, Scroll^.Properties.ContentWidth - Scroll^.Base.Box.Width),
              Scroll^.Properties.ScrollX - AEvent^.ScrollingDeltaX));

            RefreshScrolledElement(Scroll);
            {$endif}
            Ev := TTopazUIEvent.Create(uieScroll, Scroll);
            Scroll^.Dispatch(@Ev);
            Result := True;
          end;
        end;
      end;

    uieContextMenu: begin
      if Assigned(Hit) then
        Result := Hit^.Dispatch(AEvent);

      if not Result then begin
        Menu := ContextMenu;
        Cur := Hit;

        while Assigned(Cur) do begin
          if Assigned(Cur^.Properties.ContextMenu) then begin
            Menu := PTopazUIContextMenu(Cur^.Properties.ContextMenu);
            break;
          end;

          if Cur^.ParentType = eptElement then
            Cur := Cur^.ParentElement
          else
            Cur := nil;
        end;

        if Assigned(Menu) then begin
          Menu^.Show(Base.Handle, AEvent^.LocalPosition.X, AEvent^.LocalPosition.Y);
          Result := True;
        end;
      end;
    end;

    uieKeyDown, uieKeyUp, uieChar:
      if Assigned(FocusedElement) then begin
        Result := FocusedElement^.Dispatch(AEvent);

        if not Result and (AEvent^.&Type = uieKeyDown) and (AEvent^.Text = #9) then begin
          FocusNext(AEvent^.ShiftKey);
          Result := True;
        end;
      end else if (AEvent^.&Type = uieKeyDown) and (AEvent^.Text = #9) then begin
        FocusNext(AEvent^.ShiftKey);
        Result := True;
      end;
  end;
end;

procedure DetachAllElements(AWindow: PTopazUIWindow);
var
  i: SizeInt;
begin
  for i := 0 to High(AWindow^.Elements) do
    AWindow^.Elements[i]^.Detach;
end;

procedure AttachAllElements(AWindow: PTopazUIWindow);
var
  i: SizeInt;
begin
  for i := 0 to High(AWindow^.Elements) do
    AWindow^.Elements[i]^.Attach(AWindow);

  AWindow^.LayoutElements;
end;
