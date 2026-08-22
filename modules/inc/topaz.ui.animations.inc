{ Animations }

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
  Result := TimeVal.tv_sec + (TimeVal.tv_usec / 1000000.0);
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
        then break;
      S := S - (XEst - TargetX) / DX;
    end;
    S := EnsureRange(S, 0.0, 1.0);

    LUT[I] := ((Ay * S + By) * S + Cy) * S;
  end;

  Initialized := True;
end;

constructor TTopazUIAnimationCubicBezier.Create(AX1, AY1, AX2, AY2: Double);
begin
  X1 := EnsureRange(AX1, 0.0, 1.0);
  Y1 := AY1;
  X2 := EnsureRange(AX2, 0.0, 1.0);
  Y2 := AY2;
  Precompute;
end;

function TTopazUIAnimationCubicBezier.Solve(t: Double): Double;
var
  ScaledTime, Frac: Double;
  Index: Integer;
begin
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
  if AProgress >= FKeyframes[High(FKeyframes)].Progress then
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

  FCurrentValue := CalculateKeyframeValue(LoopProgress);
  if FTarget <> nil then
    if FDetailed then
      PDouble(FTarget)^ := FCurrentValue
    else
      PInt64(FTarget)^ := Round(FCurrentValue);

  if Assigned(FRedrawProc) then
    FRedrawProc();
end;

procedure TTopazUIAnimation.Cancel;
begin
  FState := asFinished;
end;

{ TTopazUIAnimationManager }

constructor TTopazUIAnimationManager.Create;
begin
  inherited Create;

  FAnimations := TList.Create;
  FLastTime := GetEngineTimeSec;
end;

destructor TTopazUIAnimationManager.Destroy;
begin
  Clear;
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
  Result := TTopazUIAnimation.Create(ATarget, ADurationSec);
  FAnimations.Add(Result);
end;

function TTopazUIAnimationManager.CreateKeyframeAnimation(ATarget: PInt64;
  ADurationSec: Double): TTopazUIAnimation;
begin
  Stop(ATarget);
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

  for I := FAnimations.Count - 1 downto 0 do begin
    Anim := TTopazUIAnimation(FAnimations[I]);

    if Anim.Target = ATarget then begin
      Anim.Free;
      FAnimations.Delete(I);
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
end;

procedure TTopazUIAnimationManager.Update;
var
  I: Integer;
  Anim: TTopazUIAnimation;
begin
  FCurrentTime := GetEngineTimeSec;
  FDeltaTime := FCurrentTime - FLastTime;
  FLastTime := FCurrentTime;

  for I := FAnimations.Count - 1 downto 0 do begin
    Anim := TTopazUIAnimation(FAnimations[I]);
    Anim.Update(FDeltaTime);

    if Anim.State = asFinished then begin
      Anim.Free;
      FAnimations.Delete(I);
    end;
  end;
end;

