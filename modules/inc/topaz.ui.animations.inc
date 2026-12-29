{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

{$ifdef Windows}
var
  PerfFrequency: Int64;
{$endif}

function GetEngineTimeSec: Double;
{$ifdef Windows}
var
  Counter: Int64;
begin
  if PerfFrequency = 0 then
    QueryPerformanceFrequency(PerfFrequency);

  QueryPerformanceCounter(Counter{%H-});
  Result := Counter / PerfFrequency;
end;
{$else}
var
  TimeVal: TTimeVal;
begin
  FpGetTimeOfDay(@TimeVal, nil);
  Result := Double(TimeVal.tv_sec) + Double(TimeVal.tv_usec) / Double(1000000);
end;
{$endif}

{ TTopazUIAnimationCubicBezier }

procedure TTopazUIAnimationCubicBezier.Precompute;
var
  I, J: Integer;
  TargetX, S, XEst, DX: Double;
  Cx, Bx, Ax, Cy, By, Ay: Double;
begin
  if (X1 = Y1) and (X2 = Y2) then begin
    for I := 0 to ANIM_BEZIER_LUT_SIZE do
      LUT[I] := I / ANIM_BEZIER_LUT_SIZE;

    Initialized := True;
    exit;
  end;

  Cx := 3.0 * X1;
  Bx := 3.0 * (X2 - X1) - Cx;
  Ax := 1.0 - Cx - Bx;
  Cy := 3.0 * Y1;
  By := 3.0 * (Y2 - Y1) - Cy;
  Ay := 1.0 - Cy - By;

  for I := 0 to ANIM_BEZIER_LUT_SIZE do begin
    TargetX := I / ANIM_BEZIER_LUT_SIZE;
    S := TargetX;

    for J := 1 to 8 do begin
      XEst := ((Ax * S + Bx) * S + Cx) * S;
      DX := (3.0 * Ax * S + 2.0 * Bx) * S + Cx;
      if Abs(DX) < 1e-6
        then
        break;
      S := S - (XEst - TargetX) / DX;
    end;
    S := EnsureRange(S, 0.0, 1.0);

    LUT[I] := ((Ay * S + By) * S + Cy) * S;
  end;

  Initialized := True;
end;

constructor TTopazUIAnimationCubicBezier.Create(AX1, AY1, AX2, AY2: Double);
begin
  Self := Default(TTopazUIAnimationCubicBezier);
  X1 := EnsureRange(AX1, 0.0, 1.0);
  Y1 := AY1;
  X2 := EnsureRange(AX2, 0.0, 1.0);
  Y2 := AY2;
  Precompute;
end;

function TTopazUIAnimationCubicBezier.SolveSteps(t: Double): Double;
var
  Current, Denominator: Int64;
begin
  if t >= 1.0 then
    exit(1.0);
  if t < 0.0 then
    t := 0.0;

  Current := Floor(t * StepCount);
  if StepJump in [asjStart, asjBoth] then
    Inc(Current);

  case StepJump of
    asjNone: Denominator := StepCount - 1;
    asjBoth: Denominator := StepCount + 1;
  else
    Denominator := StepCount;
  end;

  if Denominator < 1 then
    exit(1.0);
  Result := EnsureRange(Current / Denominator, 0.0, 1.0);
end;

function TTopazUIAnimationCubicBezier.SolvePoints(t: Double): Double;
var
  I, Last: Integer;
  Span: Double;
begin
  Last := High(Points);
  if Last < 0 then
    exit(t);
  if t <= Points[0].X then
    exit(Points[0].Y);
  if t >= Points[Last].X then
    exit(Points[Last].Y);

  I := 0;
  while (I < Last - 1) and (Points[I + 1].X <= t) do
    Inc(I);

  Span := Points[I + 1].X - Points[I].X;
  if Span <= 0 then
    exit(Points[I + 1].Y);
  Result := Points[I].Y + (Points[I + 1].Y - Points[I].Y) * ((t - Points[I].X) / Span);
end;

function TTopazUIAnimationCubicBezier.Solve(t: Double): Double;
var
  ScaledTime, Frac: Double;
  Index: Integer;
begin
  case Kind of
    aekSteps: exit(SolveSteps(t));
    aekPoints: exit(SolvePoints(t));
    aekCallback: if Assigned(Func) then
      exit(Func(t))
    else
      exit(t);
  end;

  if t <= 0.0 then
    exit(0.0);
  if t >= 1.0 then
    exit(1.0);

  if not Initialized then
    Precompute;

  ScaledTime := t * ANIM_BEZIER_LUT_SIZE;
  Index := Trunc(ScaledTime);

  if Index >= ANIM_BEZIER_LUT_SIZE then
    exit(LUT[ANIM_BEZIER_LUT_SIZE]);

  Frac := ScaledTime - Index;

  Result := LUT[Index] + (LUT[Index + 1] - LUT[Index]) * Frac;
end;

class function TTopazUIAnimationCubicBezier.Steps(ACount: Integer;
  AJump: TTopazUIAnimationStepJump): TTopazUIAnimationCubicBezier;
begin
  Result.Create(0, 0, 1, 1);
  Result.Kind := aekSteps;
  Result.StepCount := Math.Max(1, ACount);
  Result.StepJump := AJump;
end;

class function TTopazUIAnimationCubicBezier.FromFunction(
  AFunc: TTopazUIAnimationEasingFunc): TTopazUIAnimationCubicBezier;
begin
  Result.Create(0, 0, 1, 1);
  Result.Kind := aekCallback;
  Result.Func := AFunc;
end;

class function TTopazUIAnimationCubicBezier.FromPoints(
  const APoints: array of TTopazUIAnimationEasingPoint): TTopazUIAnimationCubicBezier;
var
  I: Integer;
begin
  Result.Create(0, 0, 1, 1);
  Result.Kind := aekPoints;
  SetLength(Result.Points, Length(APoints));
  for I := 0 to High(APoints) do
    Result.Points[I] := APoints[I];
end;

class function TTopazUIAnimationCubicBezier.Linear: TTopazUIAnimationCubicBezier;
begin
  Result.Create(0, 0, 1, 1);
end;

class function TTopazUIAnimationCubicBezier.Ease: TTopazUIAnimationCubicBezier;
begin
  Result.Create(0.25, 0.10, 0.25, 1.00);
end;

class function TTopazUIAnimationCubicBezier.EaseIn: TTopazUIAnimationCubicBezier;
begin
  Result.Create(0.42, 0.00, 1.00, 1.00);
end;

class function TTopazUIAnimationCubicBezier.EaseOut: TTopazUIAnimationCubicBezier;
begin
  Result.Create(0.00, 0.00, 0.58, 1.00);
end;

class function TTopazUIAnimationCubicBezier.EaseInOut: TTopazUIAnimationCubicBezier;
begin
  Result.Create(0.42, 0.00, 0.58, 1.00);
end;

{ TTopazUIAnimation }

function TTopazUIAnimation.CalculateKeyframeValue(AProgress: Double): Double;
var
  I: Integer;
  K1, K2: TTopazUIAnimationKeyframe;
  LocalT, EasedT: Double;
begin
  if Length(FKeyframes) = 0 then
    exit(FCurrentValue);
  if Length(FKeyframes) = 1 then
    exit(FKeyframes[0].Value);

  AProgress := EnsureRange(AProgress, 0.0, 1.0);

  if AProgress <= FKeyframes[0].Progress then
    exit(FKeyframes[0].Value);
  if AProgress > FKeyframes[High(FKeyframes)].Progress then
    exit(FKeyframes[High(FKeyframes)].Value);

  for I := 0 to High(FKeyframes) - 1 do begin
    if (AProgress >= FKeyframes[I].Progress) and (AProgress <= FKeyframes[I + 1].Progress) then begin
      K1 := FKeyframes[I];
      K2 := FKeyframes[I + 1];

      if SameValue(K1.Progress, K2.Progress) then
        LocalT := 1.0
      else
        LocalT := (AProgress - K1.Progress) / (K2.Progress - K1.Progress);

      EasedT := K1.Easing.Solve(LocalT);
      exit(K1.Value + (K2.Value - K1.Value) * EasedT);
    end;
  end;

  Result := FKeyframes[High(FKeyframes)].Value;
end;

procedure TTopazUIAnimation.SortKeyframes;
var
  I, J: Integer;
  Tmp: TTopazUIAnimationKeyframe;
begin
  for I := 0 to High(FKeyframes) - 1 do
    for J := I + 1 to High(FKeyframes) do
      if FKeyframes[I].Progress > FKeyframes[J].Progress then begin
        Tmp := FKeyframes[I];
        FKeyframes[I] := FKeyframes[J];
        FKeyframes[J] := Tmp;
      end;
end;

constructor TTopazUIAnimation.Create(ATarget: PDouble; ADurationSec: Double);
begin
  inherited Create;

  FTarget := ATarget;
  FDuration := Max(0.0001, ADurationSec);
  FDelay := 0.0;
  FElapsedTime := 0.0;
  FLoopCount := 1;
  FDirection := adNormal;
  FState := asPending;
  FRedrawProc := nil;
  SetLength(FKeyframes, 0);
  FDetailed := True;

  if FTarget <> nil then
    FCurrentValue := Double(FTarget^)
  else
    FCurrentValue := 0.0;
end;

constructor TTopazUIAnimation.Create(ATarget: PInt64; ADurationSec: Double);
begin
  inherited Create;

  FTarget := ATarget;
  FDuration := Max(0.0001, ADurationSec);
  FDelay := 0.0;
  FElapsedTime := 0.0;
  FLoopCount := 1;
  FDirection := adNormal;
  FState := asPending;
  FRedrawProc := nil;
  SetLength(FKeyframes, 0);
  FDetailed := False;

  if FTarget <> nil then
    FCurrentValue := Int64(FTarget^)
  else
    FCurrentValue := 0;
end;

destructor TTopazUIAnimation.Destroy;
begin
  SetLength(FKeyframes, 0);

  inherited Destroy;
end;

function TTopazUIAnimation.AddKeyframe(AProgressPercent, AValue: Double
  ): TTopazUIAnimation;
begin
  Result := AddKeyframe(AProgressPercent, AValue, TTopazUIAnimationCubicBezier.Linear);
end;

function TTopazUIAnimation.AddKeyframe(AProgressPercent, AValue: Double;
  AEasing: TTopazUIAnimationCubicBezier): TTopazUIAnimation;
var
  Len: Integer;
begin
  Len := Length(FKeyframes);
  SetLength(FKeyframes, Len + 1);
  FKeyframes[Len].Progress := EnsureRange(AProgressPercent, 0.0, 1.0);
  FKeyframes[Len].Value := AValue;
  FKeyframes[Len].Easing := AEasing;
  SortKeyframes;
  Result := Self;
end;

function TTopazUIAnimation.SetLoop(ACount: Integer): TTopazUIAnimation;
begin
  FLoopCount := ACount;
  Result := Self;
end;

function TTopazUIAnimation.SetDirection(ADir: TTopazUIAnimationDirection
  ): TTopazUIAnimation;
begin
  FDirection := ADir;
  Result := Self;
end;

function TTopazUIAnimation.SetDelay(ADelaySec: Double): TTopazUIAnimation;
begin
  FDelay := Max(0.0, ADelaySec);
  Result := Self;
end;

function TTopazUIAnimation.SetRedrawProc(AHandler: TTopazUIAnimationRedrawProc
  ): TTopazUIAnimation;
begin
  FRedrawProc := AHandler;
  Result := Self;
end;

procedure TTopazUIAnimation.Update(ADeltaTime: Double);
var
  ActiveTime, RawProgress, LoopProgress: Double;
  CurrentLoop: Integer;
  IsReverseIteration: Boolean;
begin
  if FState = asFinished then
    exit;

  FElapsedTime := FElapsedTime + ADeltaTime;

  if FElapsedTime < FDelay then begin
    FState := asPending;
    exit;
  end;

  FState := asRunning;
  ActiveTime := FElapsedTime - FDelay;
  CurrentLoop := Trunc(ActiveTime / FDuration) + 1;

  if (FLoopCount <> ANIM_INFINITE_LOOPS) and (CurrentLoop > FLoopCount) then begin
    FState := asFinished;
    if FDirection in [adReverse, adAlternateReverse] then
      LoopProgress := 0.0
    else
      LoopProgress := 1.0;
  end;

  if FState <> asFinished then begin
    RawProgress := Frac(ActiveTime / FDuration);

    if (RawProgress = 0.0) and (ActiveTime > 0.0) then
      RawProgress := 1.0;

    case FDirection of
      adNormal:
        IsReverseIteration := False;
      adReverse:
        IsReverseIteration := True;
      adAlternate:
        IsReverseIteration := (CurrentLoop mod 2 = 0);
      adAlternateReverse:
        IsReverseIteration := (CurrentLoop mod 2 <> 0);
    end;

    if IsReverseIteration then
      LoopProgress := 1.0 - RawProgress
    else
      LoopProgress := RawProgress;
  end;

  FProgress := LoopProgress;
  FCurrentValue := CalculateKeyframeValue(LoopProgress);
  if FTarget <> nil then
    if FDetailed then
      PDouble(FTarget)^ := FCurrentValue
    else
      PInt64(FTarget)^ := Round(FCurrentValue);

  if Assigned(FRedrawProc) then
    FRedrawProc();
end;

function TTopazUIAnimation.SetFinishedProc(AHandler: TTopazUIAnimationRedrawProc
  ): TTopazUIAnimation;
begin
  FFinishedProc := AHandler;
  Result := Self;
end;

procedure TTopazUIAnimation.NotifyFinished;
begin
  if Assigned(FFinishedProc) then
    FFinishedProc();
end;

procedure TTopazUIAnimation.Cancel;
begin
  FState := asFinished;
  FFinishedProc := nil;
end;

{ TTopazUIAnimationManager }

constructor TTopazUIAnimationManager.Create;
begin
  inherited Create;

  FAnimations := TList.Create;
  FElementAnimations := TList.Create;
  FFinishing := TList.Create;
  FGraveyard := TList.Create;
  FLastTime := GetEngineTimeSec;
end;

destructor TTopazUIAnimationManager.Destroy;
begin
  Clear;
  FGraveyard.Free;
  FFinishing.Free;
  FElementAnimations.Free;
  FAnimations.Free;

  inherited Destroy;
end;

function TTopazUIAnimationManager.Animate(ATarget: PDouble; AFromVal, AToVal,
  ADurationSec: Double; AEasing: TTopazUIAnimationCubicBezier
  ): TTopazUIAnimation;
begin
  Result := CreateKeyframeAnimation(ATarget, ADurationSec);
  Result.AddKeyframe(0.0, AFromVal, AEasing);
  Result.AddKeyframe(1.0, AToVal, TTopazUIAnimationCubicBezier.Linear);
end;

function TTopazUIAnimationManager.Animate(ATarget: PDouble; AToVal,
  ADurationSec: Double; AEasing: TTopazUIAnimationCubicBezier
  ): TTopazUIAnimation;
var
  StartVal: Double;
begin
  if ATarget <> nil then
    StartVal := ATarget^
  else
    StartVal := 0.0;

  Result := Animate(ATarget, StartVal, AToVal, ADurationSec, AEasing);
end;

function TTopazUIAnimationManager.Animate(ATarget: PInt64; AFromVal,
  AToVal: Int64; ADurationSec: Double; AEasing: TTopazUIAnimationCubicBezier
  ): TTopazUIAnimation;
begin
  Result := CreateKeyframeAnimation(ATarget, ADurationSec);
  Result.AddKeyframe(0.0, AFromVal, AEasing);
  Result.AddKeyframe(1.0, AToVal, TTopazUIAnimationCubicBezier.Linear);
end;

function TTopazUIAnimationManager.Animate(ATarget: PInt64; AToVal: Int64;
  ADurationSec: Double; AEasing: TTopazUIAnimationCubicBezier
  ): TTopazUIAnimation;
var
  StartVal: Int64;
begin
  if ATarget <> nil then
    StartVal := ATarget^
  else
    StartVal := 0;

  Result := Animate(ATarget, StartVal, AToVal, ADurationSec, AEasing);
end;

function TTopazUIAnimationManager.CreateKeyframeAnimation(ATarget: PDouble;
  ADurationSec: Double): TTopazUIAnimation;
begin
  Stop(ATarget);
  if FAnimations.Count = 0 then
    FLastTime := GetEngineTimeSec;
  Result := TTopazUIAnimation.Create(ATarget, ADurationSec);
  FAnimations.Add(Result);
end;

function TTopazUIAnimationManager.CreateKeyframeAnimation(ATarget: PInt64;
  ADurationSec: Double): TTopazUIAnimation;
begin
  Stop(ATarget);
  if FAnimations.Count = 0 then
    FLastTime := GetEngineTimeSec;
  Result := TTopazUIAnimation.Create(ATarget, ADurationSec);
  FAnimations.Add(Result);
end;

procedure TTopazUIAnimationManager.Stop(ATarget: Pointer);
var
  I: Integer;
  Anim: TTopazUIAnimation;
begin
  if ATarget = nil then
    exit;

  for I := FFinishing.Count - 1 downto 0 do begin
    Anim := TTopazUIAnimation(FFinishing[I]);
    if Anim.Target = ATarget then
      Anim.Cancel;
  end;

  for I := FAnimations.Count - 1 downto 0 do begin
    Anim := TTopazUIAnimation(FAnimations[I]);

    if Anim.Target = ATarget then begin
      FAnimations.Delete(I);
      if FUpdating then begin
        Anim.Cancel;
        FGraveyard.Add(Anim);
      end else
        Anim.Free;
    end;
  end;
end;

procedure TTopazUIAnimationManager.Clear;
var
  I: Integer;
begin
  for I := 0 to FAnimations.Count - 1 do
    TTopazUIAnimation(FAnimations[I]).Free;
  FAnimations.Clear;
  for I := 0 to FGraveyard.Count - 1 do
    TTopazUIAnimation(FGraveyard[I]).Free;
  FGraveyard.Clear;

  for I := 0 to FElementAnimations.Count - 1 do
    TTopazUIElementAnimation(FElementAnimations[I]).Free;
  FElementAnimations.Clear;
end;

procedure TTopazUIAnimationManager.Update;
var
  I: Integer;
  Anim: TTopazUIAnimation;
  Running: array of TTopazUIAnimation;
begin
  FCurrentTime := GetEngineTimeSec;
  FDeltaTime := FCurrentTime - FLastTime;
  FLastTime := FCurrentTime;

  if FUpdating or (FAnimations.Count = 0) then
    exit;

  Running := nil;
  SetLength(Running, FAnimations.Count);
  for I := 0 to High(Running) do
    Running[I] := TTopazUIAnimation(FAnimations[I]);

  FUpdating := True;
  try
    for I := 0 to High(Running) do
      if FAnimations.IndexOf(Running[I]) >= 0 then
        Running[I].Update(FDeltaTime);
  finally
    FUpdating := False;
    for I := 0 to FGraveyard.Count - 1 do
      TTopazUIAnimation(FGraveyard[I]).Free;
    FGraveyard.Clear;
  end;

  for I := FAnimations.Count - 1 downto 0 do begin
    Anim := TTopazUIAnimation(FAnimations[I]);
    if Anim.State = asFinished then begin
      FAnimations.Delete(I);
      FFinishing.Add(Anim);
    end;
  end;

  while FFinishing.Count > 0 do begin
    Anim := TTopazUIAnimation(FFinishing[FFinishing.Count - 1]);
    try
      Anim.NotifyFinished;
    finally
      FFinishing.Remove(Anim);
      Anim.Free;
    end;
  end;

  if FAnimations.Count > 0 then
    TopazUIRequestAnimationFrames;
end;

procedure TopazUIRequestAnimationFrames;
var
  I: SizeInt;
  Windows: array of PTopazUIWindow;
begin
  if not IsTopazApplicationInitialized then
    exit;
  Windows := Copy(TopazApplication^.Windows);
  for I := 0 to High(Windows) do
    if Assigned(Windows[I]) then
      Windows[I]^.RequestAnimationFrame;
end;

type
  TUnicodeStringArray = array of UnicodeString;

function AnimParseFloat(const AText: UnicodeString; out AValue: Double): Boolean;
var
  Settings: TFormatSettings;
begin
  Settings := DefaultFormatSettings;
  Settings.DecimalSeparator := '.';
  Result := TryStrToFloat(string(Trim(AText)), AValue, Settings);
  if Result and (IsNan(AValue) or IsInfinite(AValue)) then
    Result := False;
end;

function AnimSplit(const AText: UnicodeString; ASeparator: System.WideChar): TUnicodeStringArray;
var
  I, Start: SizeInt;
begin
  Result := nil;
  Start := 1;
  for I := 1 to Length(AText) + 1 do
    if (I > Length(AText)) or (AText[I] = ASeparator) then begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := Trim(Copy(AText, Start, I - Start));
      Start := I + 1;
    end;
end;

function AnimParseLinearStops(const AArgs: UnicodeString;
  out AEasing: TTopazUIAnimationCubicBezier): Boolean;
var
  Items, Words: TUnicodeStringArray;
  Stops: array of TTopazUIAnimationEasingPoint;
  Known: array of Boolean;
  Y, P: Double;
  I, J, K, Count, Prev: SizeInt;
  Highest: Double;

  procedure Add(AY, AX: Double; AHasX: Boolean);
  begin
    SetLength(Stops, Count + 1);
    SetLength(Known, Count + 1);
    Stops[Count].Y := AY;
    Stops[Count].X := AX;
    Known[Count] := AHasX;
    Inc(Count);
  end;

begin
  Result := False;
  Count := 0;
  Items := AnimSplit(AArgs, ',');
  if Length(Items) < 2 then
    exit;

  for I := 0 to High(Items) do begin
    Words := AnimSplit(Items[I], ' ');
    J := 0;
    while (J <= High(Words)) and (Words[J] = '') do
      Inc(J);
    if J > High(Words) then
      exit;
    if not AnimParseFloat(Words[J], Y) then
      exit;
    Inc(J);

    K := 0;
    while J <= High(Words) do begin
      if Words[J] = '' then begin
        Inc(J);
        continue;
      end;
      if (Words[J][Length(Words[J])] <> '%') or
        not AnimParseFloat(Copy(Words[J], 1, Length(Words[J]) - 1), P) or (K >= 2) then
        exit;
      Add(Y, P / 100, True);
      Inc(K);
      Inc(J);
    end;
    if K = 0 then
      Add(Y, 0, False);
  end;

  if not Known[0] then begin
    Stops[0].X := 0;
    Known[0] := True;
  end;
  if not Known[Count - 1] then begin
    Stops[Count - 1].X := 1;
    Known[Count - 1] := True;
  end;

  Highest := Stops[0].X;
  for I := 1 to Count - 1 do
    if Known[I] then begin
      if Stops[I].X < Highest then
        Stops[I].X := Highest;
      Highest := Stops[I].X;
    end;

  I := 1;
  while I < Count - 1 do begin
    if Known[I] then begin
      Inc(I);
      continue;
    end;
    Prev := I - 1;
    J := I;
    while not Known[J] do
      Inc(J);
    for K := I to J - 1 do
      Stops[K].X := Stops[Prev].X + (Stops[J].X - Stops[Prev].X) * (K - Prev) / (J - Prev);
    I := J + 1;
  end;

  AEasing := TTopazUIAnimationCubicBezier.FromPoints(Stops);
  Result := True;
end;

function TopazUIParseEasing(const AText: UnicodeString;
  out AEasing: TTopazUIAnimationCubicBezier): Boolean;
var
  S: UnicodeString;
  Items: TUnicodeStringArray;
  V: array[0..3] of Double;
  I, N: Integer;
  Jump: TTopazUIAnimationStepJump;

  function Inner(const APrefix: UnicodeString; out AArgs: UnicodeString): Boolean;
  begin
    Result := (Copy(S, 1, Length(APrefix)) = APrefix) and (Copy(S, Length(S), 1) = ')');
    if Result then
      AArgs := Copy(S, Length(APrefix) + 1, Length(S) - Length(APrefix) - 1);
  end;

var
  Args: UnicodeString;
begin
  Result := True;
  S := LowerCase(Trim(AText));

  if (S = '') or (S = 'ease') then
    AEasing := TTopazUIAnimationCubicBezier.Ease
  else if S = 'linear' then
    AEasing := TTopazUIAnimationCubicBezier.Linear
  else if S = 'ease-in' then
    AEasing := TTopazUIAnimationCubicBezier.EaseIn
  else if S = 'ease-out' then
    AEasing := TTopazUIAnimationCubicBezier.EaseOut
  else if S = 'ease-in-out' then
    AEasing := TTopazUIAnimationCubicBezier.EaseInOut
  else if S = 'step-start' then
    AEasing := TTopazUIAnimationCubicBezier.Steps(1, asjStart)
  else if S = 'step-end' then
    AEasing := TTopazUIAnimationCubicBezier.Steps(1, asjEnd)
  else if Inner('cubic-bezier(', Args) then begin
    Items := AnimSplit(Args, ',');
    if Length(Items) <> 4 then
      exit(False);
    for I := 0 to 3 do
      if not AnimParseFloat(Items[I], V[I]) then
        exit(False);
    if (V[0] < 0) or (V[0] > 1) or (V[2] < 0) or (V[2] > 1) then
      exit(False);
    AEasing := TTopazUIAnimationCubicBezier.Create(V[0], V[1], V[2], V[3]);
  end else if Inner('steps(', Args) then begin
    Items := AnimSplit(Args, ',');
    if not (Length(Items) in [1, 2]) then
      exit(False);
    if not AnimParseFloat(Items[0], V[0]) or (Frac(V[0]) <> 0) or (V[0] < 1) or (V[0] > 100000) then
      exit(False);
    N := Round(V[0]);
    Jump := asjEnd;
    if Length(Items) = 2 then begin
      case Items[1] of
        'jump-start', 'start': Jump := asjStart;
        'jump-end', 'end': Jump := asjEnd;
        'jump-none': Jump := asjNone;
        'jump-both': Jump := asjBoth;
      else
        exit(False);
      end;
    end;
    if (Jump = asjNone) and (N < 2) then
      exit(False);
    AEasing := TTopazUIAnimationCubicBezier.Steps(N, Jump);
  end else if Inner('linear(', Args) then
    Result := AnimParseLinearStops(Args, AEasing)
  else
    Result := False;
end;

function TopazUIAnimatableColor(const AKey: UnicodeString): Boolean;
begin
  Result := (AKey = 'background') or (AKey = 'bordercolor') or (AKey = 'color');
end;

function TopazUIAnimatableLength(AElement: PTopazUIElement; const AKey: UnicodeString;
  const ALength: TTopazUILength; ASize: Boolean; out AValue: Double): Boolean;
var
  Bounds: TTopazUIRect;
begin
  Result := True;
  if ALength.Kind = lkPx then
    AValue := ALength.Value
  else if ALength.Kind = lkAuto then begin
    if ASize then begin
      Bounds := AElement^.AbsoluteBounds;
      if AKey = 'width' then
        AValue := Bounds.Right - Bounds.Left
      else
        AValue := Bounds.Bottom - Bounds.Top;
    end else
      AValue := 0;
  end else
    Result := False;
end;

function TopazUIAnimatableGet(AElement: PTopazUIElement; const AKey: UnicodeString;
  out AValue: Double): Boolean;
begin
  Result := True;
  AValue := 0;
  with AElement^.Properties do
    case AKey of
      'opacity': AValue := Style.Opacity;
      'width': Result := TopazUIAnimatableLength(AElement, AKey, Style.Width, True, AValue);
      'height': Result := TopazUIAnimatableLength(AElement, AKey, Style.Height, True, AValue);
      'minwidth': Result := TopazUIAnimatableLength(AElement, AKey, Style.MinWidth, False, AValue);
      'minheight': Result := TopazUIAnimatableLength(AElement, AKey, Style.MinHeight, False, AValue);
      'maxwidth': Result := TopazUIAnimatableLength(AElement, AKey, Style.MaxWidth, False, AValue);
      'maxheight': Result := TopazUIAnimatableLength(AElement, AKey, Style.MaxHeight, False, AValue);
      'left': Result := TopazUIAnimatableLength(AElement, AKey, Style.Left, False, AValue);
      'top': Result := TopazUIAnimatableLength(AElement, AKey, Style.Top, False, AValue);
      'right': Result := TopazUIAnimatableLength(AElement, AKey, Style.Right, False, AValue);
      'bottom': Result := TopazUIAnimatableLength(AElement, AKey, Style.Bottom, False, AValue);
      'value': AValue := Value;
      'scrollx': AValue := ScrollX;
      'scrolly': AValue := ScrollY;
      'radius': AValue := Style.Shape.Radius;
      'borderwidth': AValue := Style.Shape.BorderWidth;
      'flexgrow': AValue := Style.FlexGrow;
      'flexshrink': AValue := Style.FlexShrink;
      'gap', 'columngap': AValue := Style.ColumnGap;
      'rowgap': AValue := Style.RowGap;
      'padding': AValue := AElement^.Base.Box.Padding.Left;
      'margin': AValue := AElement^.Base.Box.Margins.Left;
      'fontsize':
        if Length(Text.Parts) > 0 then
          AValue := Text.Parts[0].Font.Size
        else
          Result := False;
      'background':
        if Style.Shape.Fill.Kind = bkSolid then
          AValue := Style.Shape.Fill.Color;
      'bordercolor': AValue := Style.Shape.BorderColor;
      'color':
        if Length(Text.Parts) > 0 then
          AValue := Text.Parts[0].Color
        else
          Result := False;
    else
      Result := False;
    end;
end;

procedure TopazUIAnimatableSet(AElement: PTopazUIElement; const AKey: UnicodeString;
  AValue: Double);
var
  J: SizeInt;
  Root: PTopazUIElement;
  PaintOnly: Boolean;
begin
  PaintOnly := False;
  with AElement^.Properties do
    case AKey of
      'opacity': begin
        Style.Opacity := AValue;
        PaintOnly := True;
        end;
      'width': Style.Width := TTopazUILength.Px(AValue);
      'height': Style.Height := TTopazUILength.Px(AValue);
      'minwidth': Style.MinWidth := TTopazUILength.Px(AValue);
      'minheight': Style.MinHeight := TTopazUILength.Px(AValue);
      'maxwidth': Style.MaxWidth := TTopazUILength.Px(AValue);
      'maxheight': Style.MaxHeight := TTopazUILength.Px(AValue);
      'left': Style.Left := TTopazUILength.Px(AValue);
      'top': Style.Top := TTopazUILength.Px(AValue);
      'right': Style.Right := TTopazUILength.Px(AValue);
      'bottom': Style.Bottom := TTopazUILength.Px(AValue);
      'value': begin
        Value := AValue;
        PaintOnly := True;
        end;
      'scrollx': begin
        ScrollAnimating := False;
        ScrollX := AValue;
        end;
      'scrolly': begin
        ScrollAnimating := False;
        ScrollY := AValue;
        end;
      'radius': Style.Shape.Radius := AValue;
      'borderwidth': Style.Shape.BorderWidth := AValue;
      'flexgrow': Style.FlexGrow := AValue;
      'flexshrink': Style.FlexShrink := AValue;
      'gap': begin
        Style.ColumnGap := AValue;
        Style.RowGap := AValue;
        end;
      'columngap': Style.ColumnGap := AValue;
      'rowgap': Style.RowGap := AValue;
      'padding': AElement^.Base.Box.Padding := TTopazUIBoxPart.Create(Round(AValue));
      'margin': AElement^.Base.Box.Margins := TTopazUIBoxPart.Create(Round(AValue));
      'fontsize':
        for J := 0 to High(Text.Parts) do
          Text.Parts[J].Font.Size := AValue;
      'background': begin
        Style.Shape.Fill.SetSolid(TTopazUIColor(Round(AValue)));
        PaintOnly := True;
      end;
      'bordercolor': begin
        Style.Shape.BorderColor := TTopazUIColor(Round(AValue));
        PaintOnly := True;
      end;
      'color': begin
        for J := 0 to High(Text.Parts) do
          Text.Parts[J].Color := TTopazUIColor(Round(AValue));
        PaintOnly := True;
      end;
    end;

  if AKey = 'value' then
    AElement^.UpdateNative;

  if not PaintOnly and Assigned(AElement^.Window) then begin
    Root := AElement;
    while Assigned(Root) and (Root^.ParentType = eptElement) do
      Root := Root^.ParentElement;
    if Assigned(Root) and (Root^.ParentType = eptWindow) then
      Root^.ParentWindow^.RequestLayout(AElement);
  end;
  AElement^.Invalidate;
end;

function TopazUILerpColor(AFrom, ATo, AT: Double): Double;
var
  F, T: QWord;
  Shift: Integer;
  Channel: Double;
  Accum: QWord;
begin
  F := QWord(Round(AFrom)) and $FFFFFFFF;
  T := QWord(Round(ATo)) and $FFFFFFFF;
  Accum := 0;
  for Shift := 0 to 3 do begin
    Channel := ((F shr (Shift * 8)) and $FF) +
      (Int64((T shr (Shift * 8)) and $FF) - Int64((F shr (Shift * 8)) and $FF)) * AT;
    Accum := Accum or (QWord(EnsureRange(Round(Channel), 0, 255)) shl (Shift * 8));
  end;
  Result := Accum;
end;

{ TTopazUIElementAnimation }

destructor TTopazUIElementAnimation.Destroy;
begin
  FEasingOwner.Free;
  inherited Destroy;
end;

procedure TTopazUIElementAnimation.Apply;
begin
  if FIsColor then
    TopazUIAnimatableSet(FElement, FKey, TopazUILerpColor(FFrom, FTo, FValue))
  else
    TopazUIAnimatableSet(FElement, FKey, FValue);
end;

procedure TTopazUIElementAnimation.Tick;
begin
  Apply;
end;

procedure TTopazUIElementAnimation.Finished;
var
  Ev: TTopazUIEvent;
  El: PTopazUIElement;
  PropName: UnicodeString;
begin
  El := FElement;
  PropName := FKey;
  FManager.FElementAnimations.Remove(Self);
  Self.Free;

  Ev := TTopazUIEvent.Create(uieAnimationEnd, El);
  Ev.Text := PropName;
  El^.Dispatch(@Ev);
end;

{ TTopazUIAnimationManager }

function TTopazUIAnimationManager.AnimateElement(AElement: PTopazUIElement;
  const AKey: UnicodeString; AHasFrom: Boolean; AFromVal, AToVal, ADurationSec,
  ADelaySec: Double; AEasing: TTopazUIAnimationCubicBezier; ALoops: Integer;
  ADirection: TTopazUIAnimationDirection; AEasingOwner: TObject): Boolean;
var
  Item: TTopazUIElementAnimation;
  Start: Double;
  Immediate: Boolean;
begin
  Result := False;
  if not AHasFrom and not TopazUIAnimatableGet(AElement, AKey, Start) then begin
    AEasingOwner.Free;
    exit;
  end;
  if AHasFrom then
    Start := AFromVal;

  StopElement(AElement, AKey);

  Immediate := Assigned(AElement^.Window) and (weNoAnimations in AElement^.Window^.Effects);
  if Immediate then begin
    TopazUIAnimatableSet(AElement, AKey, AToVal);
    AEasingOwner.Free;
    Result := True;
    exit;
  end;

  Item := TTopazUIElementAnimation.Create;
  Item.FManager := Self;
  Item.FEasingOwner := AEasingOwner;
  Item.FElement := AElement;
  Item.FKey := AKey;
  Item.FIsColor := TopazUIAnimatableColor(AKey);
  Item.FFrom := Start;
  Item.FTo := AToVal;
  FElementAnimations.Add(Item);

  if Item.FIsColor then begin
    Item.FValue := 0;
    Item.FAnimation := Animate(PDouble(@Item.FValue), 0.0, 1.0, ADurationSec, AEasing);
  end else begin
    Item.FValue := Start;
    Item.FAnimation := Animate(PDouble(@Item.FValue), Start, AToVal, ADurationSec, AEasing);
  end;

  Item.FAnimation
    .SetDelay(ADelaySec)
    .SetLoop(ALoops)
    .SetDirection(ADirection)
    .SetRedrawProc(@Item.Tick)
    .SetFinishedProc(@Item.Finished);

  if Assigned(AElement^.Window) then
    AElement^.Window^.RequestAnimationFrame;
  Result := True;
end;

procedure TTopazUIAnimationManager.StopElement(AElement: PTopazUIElement;
  const AKey: UnicodeString);
var
  I: Integer;
  Item: TTopazUIElementAnimation;
begin
  for I := FElementAnimations.Count - 1 downto 0 do begin
    Item := TTopazUIElementAnimation(FElementAnimations[I]);
    if (Item.FElement = AElement) and ((AKey = '') or (Item.FKey = AKey)) then begin
      FElementAnimations.Delete(I);
      Stop(@Item.FValue);
      Item.Free;
    end;
  end;
end;

function TTopazUIAnimationManager.IsElementAnimating(AElement: PTopazUIElement;
  const AKey: UnicodeString): Boolean;
var
  I: Integer;
  Item: TTopazUIElementAnimation;
begin
  for I := 0 to FElementAnimations.Count - 1 do begin
    Item := TTopazUIElementAnimation(FElementAnimations[I]);
    if (Item.FElement = AElement) and ((AKey = '') or (Item.FKey = AKey)) then
      exit(True);
  end;
  Result := False;
end;

procedure TopazUIStopElementAnimations(AElement: PTopazUIElement);
begin
  if IsTopazApplicationInitialized and Assigned(TopazApplication^.Animations) then
    TopazApplication^.Animations.StopElement(AElement);
end;

