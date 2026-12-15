{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

type

  { TTopazPipelineStage }

  TTopazPipelineStage = (psEmpty, psArray, psRange, psGenerate, psIterate,
    psMap, psFilter, psPeek, psSkip, psLimit, psTakeWhile, psDropWhile,
    psConcat, psFlatMap, psDistinct, psSorted, psLines);

  { TTopazPipelineBuckets }

  TTopazPipelineBuckets = specialize TTopazHashMap<UInt64,
    TTopazXObjectArray, TTopazHashMapUInt64Function>;

  { TTopazNativePipelineData }

  TTopazNativePipelineData = class(TTopazXObjectTypData)
  private
    procedure Remember(AValue: TTopazXObject);
    procedure PrepareSorted;
    function IsSortedBefore(const A, B: TTopazXObject;
      const AParams: array of Pointer): Boolean;
  public
    Alias, Input, Other, Callback, Current, Child: TTopazXObject;
    Stage: TTopazPipelineStage;
    Initialized, Linked, Closed, Evaluating, Finished, LeaveOpen: Boolean;
    Number, Boundary, Step, Maximum: Int64;
    Index, ExpectedSize, ItemCount, Ticks, Comparisons: SizeInt;
    Items: TTopazXObjectArray;
    Buckets: TTopazPipelineBuckets;
    LineHandle: TTopazStreamHandle;

    destructor Destroy; override;

    function Clone(ANewHost: TTopazXObject): TTopazXObjectTypData; override;
    function Pull(out AValue: TTopazXObject): Boolean;
    procedure Close;
  end;

  { TTopazXTypeNativeArrayOperations }

  TTopazXTypeNativeArrayOperations = class(TTopazXTypeComponent)
  private
    FArrayType: TTopazXTypeArray;
    FElementType: TTopazXType;
    FLazy: Boolean;
  public
    constructor Create(AVM: TTopazXVirtualMachine;
      AArrayType: TTopazXTypeArray; ALazy: Boolean); reintroduce;

    procedure Setup; override;
    function DefaultValue: TTopazXObject; override;
    procedure InitializeObject(AObject: TTopazXObject); override;
    procedure FinalizeObject(AObject: TTopazXObject); override;

    property ElementType: TTopazXType read FElementType;
  end;

  { TTopazPipelineTerminal }

  TTopazPipelineTerminal = (ptCount, ptForEach, ptAny, ptAll, ptNone,
    ptArray, ptSum, ptReduce, ptFirst, ptMin, ptMax, ptTryReduce, ptAverage);

function PipelineData(AObject: TTopazXObject): TTopazNativePipelineData;
begin
  if not Assigned(AObject) or
    not (AObject.TypData is TTopazNativePipelineData) then
    raise EArgumentException.Create(TopazMessage(tmAnArrayStreamIsRequired));

  Result := TTopazNativePipelineData(AObject.TypData);
  while Assigned(Result.Alias) do
    Result := TTopazNativePipelineData(Result.Alias.TypData);
end;

function OpenPipeline(AObject: TTopazXObject): TTopazNativePipelineData;
begin
  Result := PipelineData(AObject);
  if not Result.Initialized or Result.Closed or Result.Linked or
    Result.Evaluating then
    raise EInvalidOperation.Create(
        TopazMessage(tmArrayStreamIsUninitializedLinkedConsumedOr));
end;

function PipelineFunction(AObject: TTopazXObject): TTopazXFunctionOverload;
begin
  Result := nil;
  if not Assigned(AObject) then
    raise EArgumentException.Create(TopazMessage(tmACallbackFunctionIsRequired));

  case AObject.TargetType.Kind of
    okEvent:
      if TTopazXTypeEventList(AObject.Data).Count = 1 then
        Result := TTopazXTypeEventList(AObject.Data)[0].Func;
    okFunctionOverloads:
      if TTopazXFunctionOverloads(AObject.Data).Count = 1 then
        Result := TTopazXFunctionOverloads(AObject.Data)[0];
  end;
  if not Assigned(Result) or
    ([fpfAsync, fpfGenerator, fpfMethod] * Result.Prototype.Flags <> []) then
    raise EArgumentException.Create(
        TopazMessage(tmArrayCallbacksRequireOneSynchronousUnboundFunction));
end;

function PipelineCall(AVM: TTopazXVirtualMachine; ACallback: TTopazXObject;
  const AArgs: TTopazXObjectArray; out AResult: TTopazXObject): Boolean;
begin
  Result := AVM.TryCallCallback(PipelineFunction(ACallback), AArgs, AResult);
end;

procedure CheckPipelineCallback(ACallback: TTopazXObject;
  AElementType, AReturnType: TTopazXType; ACount: SizeInt);
var
  Func: TTopazXFunctionOverload;
  ReturnType: TTopazXType;
  I: SizeInt;
begin
  Func := PipelineFunction(ACallback);
  if Length(Func.Prototype.Params.Properties) <> ACount then
    raise EArgumentException.Create(TopazMessage(tmArrayCallbackHasTheWrongParameterCount));

  for I := 0 to ACount - 1 do
    if (Func.Prototype.Params.Properties[I].RefType = prfRef) or
      (not TTopazXType(Func.Prototype.Params.Properties[I].XType).IsAuto and
        (TTopazXType(Func.Prototype.Params.Properties[I].XType).WithoutAlias <>
          AElementType.WithoutAlias)) then
      raise EArgumentException.Create(
          TopazMessage(tmArrayCallbackParameterMustBe, [I + 1, AElementType.Name]));

  ReturnType := TTopazXType(Func.Prototype.ReturnXType);
  if Assigned(ReturnType) <> Assigned(AReturnType) then
    raise EArgumentException.Create(TopazMessage(tmArrayCallbackHasTheWrongReturnType));
  if Assigned(ReturnType) and
    (ReturnType.WithoutAlias <> AReturnType.WithoutAlias) then
    raise EArgumentException.Create(
        TopazMessage(tmArrayCallbackMustReturn, [AReturnType.Name]));
end;

function PipelineCopyValue(AValue: TTopazXObject): TTopazXObject;
begin
  if AValue.TargetType.Kind in [okInstance, okArray, okMap, okEvent, okGenerator] then
    exit(AValue);

  Result := AValue.Clone;
  Result.IsLiteral := False;
  Result.Collector := AValue.Typ.VM.GC;
end;

function PipelineArrayType(AVM: TTopazXVirtualMachine;
  AElementType: TTopazXType): TTopazXType;
begin
  AVM.AddArrayType('', AElementType.NameHash);
  Result := TTopazXType(AVM.GetGlobalType(
    Hash('ARRAY(' + AElementType.Name + ')')));
end;

function ArrayStreamType(AVM: TTopazXVirtualMachine;
  AArrayType: TTopazXTypeArray): TTopazXTypeNativeArrayOperations;
var
  CacheName: UnicodeString;
begin
  CacheName := '!ARRAYSTREAM(' + AArrayType.Name + ')';
  if AVM.HasGlobalType(Hash(CacheName)) then
    exit(TTopazXTypeNativeArrayOperations(AVM.GetGlobalType(Hash(CacheName))));

  Result := TTopazXTypeNativeArrayOperations.Create(AVM, AArrayType, True);
  try
    Result.Setup;
  except
    Result.Free;
    raise;
  end;
  AVM.GlobalTypes[Hash(CacheName)] := Result;
end;

function PipelineTypeFor(AVM: TTopazXVirtualMachine;
  AElementType: TTopazXType): TTopazXTypeNativeArrayOperations;
begin
  if not Assigned(AElementType) or not AElementType.IsDeclarable then
    raise EArgumentException.Create(TopazMessage(tmAStreamCallbackMustDeclareAValue));

  Result := ArrayStreamType(AVM,
    TTopazXTypeArray(PipelineArrayType(AVM, AElementType)));
end;

{ The names String and UnicodeString are two type objects with the same
  representation. A value of one must count as an element of the other. }
function PipelineSameElement(AFirst, ASecond: TTopazXType): Boolean;
begin
  Result := (AFirst = ASecond) or
    ((AFirst is TTopazXTypeString) and (ASecond is TTopazXTypeString) and
     (TTopazXTypeString(AFirst).Coding = TTopazXTypeString(ASecond).Coding) and
     (TTopazXTypeString(AFirst).Coding <> tscCustom));
end;

function PipelineElementType(AObject: TTopazXObject): TTopazXType;
begin
  if AObject.TargetType is TTopazXTypeArray then
    Result := TTopazXTypeArray(AObject.TargetType).ArrayType.WithoutAlias
  else if AObject.TargetType is TTopazXTypeNativeArrayOperations then
    Result := TTopazXTypeNativeArrayOperations(AObject.TargetType).ElementType
  else
    raise EArgumentException.Create(TopazMessage(tmAnArrayOrItsLazyStreamView));
end;

function PipelineFromArray(AVM: TTopazXVirtualMachine;
  AArray: TTopazXObject): TTopazXObject;
var
  Data: TTopazNativePipelineData;
begin
  if not (AArray.TargetType is TTopazXTypeArray) then
    raise EArgumentException.Create(TopazMessage(tmAnArraySourceIsRequired));

  Result := TTopazXObject.New(AVM,
    ArrayStreamType(AVM, TTopazXTypeArray(AArray.TargetType)));
  Data := PipelineData(Result);
  Data.Stage := psArray;
  Data.Initialized := True;
  Data.Input := AArray;
  Data.ExpectedSize := TTopazXTypeArrayData(AArray.TypData).Size;
  Data.Host.AddChild(AArray);
end;

{ TTopazNativePipelineData }

procedure TTopazNativePipelineData.Remember(AValue: TTopazXObject);
begin
  if Current = AValue then
    exit;

  if Assigned(AValue) then
    Host.AddChild(AValue);
  if Assigned(Current) then
    Host.RemoveChild(Current);
  Current := AValue;
end;

destructor TTopazNativePipelineData.Destroy;
begin
  Buckets.Free;
  if Assigned(LineHandle) then begin
    if not LeaveOpen then
      LineHandle.Close;
    LineHandle.ReleaseReference;
  end;

  inherited Destroy;
end;

function TTopazNativePipelineData.Clone(
  ANewHost: TTopazXObject): TTopazXObjectTypData;
var
  Data: TTopazNativePipelineData;
begin
  if Assigned(Host.Collector) and not ANewHost.IsManaged then
    ANewHost.Collector := Host.Collector;

  Data := TTopazNativePipelineData.Create(ANewHost);
  Data.Alias := Host;
  ANewHost.AddChild(Host);
  Result := Data;
end;

procedure TTopazNativePipelineData.Close;
begin
  if Closed then
    exit;

  Closed := True;
  if not Assigned(Alias) then begin
    if Assigned(Child) then
      PipelineData(Child).Close;
    if Assigned(Input) and (Input.TypData is TTopazNativePipelineData) then
      PipelineData(Input).Close;
    if Assigned(Other) then
      PipelineData(Other).Close;
    if Assigned(LineHandle) and not LeaveOpen then
      LineHandle.Close;
  end;

  if Assigned(LineHandle) then begin
    LineHandle.ReleaseReference;
    LineHandle := nil;
  end;
  FreeAndNil(Buckets);
  Items := nil;
  Alias := nil;
  Input := nil;
  Other := nil;
  Callback := nil;
  Current := nil;
  Child := nil;
  Host.ClearChildren;
end;

function TTopazNativePipelineData.IsSortedBefore(const A, B: TTopazXObject;
  const AParams: array of Pointer): Boolean;
begin
  if (Comparisons and 1023) = 0 then
    TTopazXVirtualMachine(Host.Typ.VM).CheckNativeExecution;
  Inc(Comparisons);

  Result := B.Compare(A) > 0;
end;

procedure TTopazNativePipelineData.PrepareSorted;
var
  Value: TTopazXObject;
begin
  while PipelineData(Input).Pull(Value) do begin
    if ItemCount >= Maximum then
      raise ERangeError.Create(TopazMessage(tmSortedExceededMaxElements));

    if ItemCount = Length(Items) then begin
      if ItemCount > (Maximum - 16) div 2 then
        SetLength(Items, Maximum)
      else
        SetLength(Items, ItemCount * 2 + 16);
    end;
    Items[ItemCount] := PipelineCopyValue(Value);
    Host.AddChild(Items[ItemCount]);
    Inc(ItemCount);
  end;

  if not TTopazXVirtualMachine(Host.Typ.VM).NativeExecutionActive then
    exit;

  PipelineData(Input).Close;
  SetLength(Items, ItemCount);
  Comparisons := 0;
  TTopazArraySorter.specialize Sort<TTopazXObject>(Items, @IsSortedBefore, []);
  Finished := True;
end;

function TTopazNativePipelineData.Pull(out AValue: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine;
  Value, Mapped: TTopazXObject;
  Source: TTopazXTypeArrayData;
  Bucket: TTopazXObjectArray;
  Key: UInt64;
  I: SizeInt;
  Match, Seen: Boolean;
  Line: UnicodeString;
begin
  Result := False;
  AValue := nil;
  VM := TTopazXVirtualMachine(Host.Typ.VM);
  if Closed or not VM.NativeExecutionActive then
    exit;
  Inc(Ticks);
  if Ticks = 1024 then begin
    Ticks := 0;
    VM.CheckNativeExecution;
  end;

  case Stage of
    psEmpty: exit;
    psArray: begin
      Source := TTopazXTypeArrayData(Input.TypData);
      if Source.Size <> ExpectedSize then
        raise EInvalidOperation.Create(
            TopazMessage(tmSourceArrayChangedSizeDuringTraversal));
      if Index >= Source.Size then
        exit;
      Value := Source[Index];
      Inc(Index);
    end;
    psRange: begin
      if Finished or ((Step > 0) and (Number >= Boundary)) or
        ((Step < 0) and (Number <= Boundary)) then
        exit;
      Value := TTopazXTypeInteger(VM.BasicTypeByKind(okInt64)).CreateObjectLong(Number);
      Value.Collector := VM.GC;
      if ((Step > 0) and (Number > High(Int64) - Step)) or
        ((Step < 0) and (Number < Low(Int64) - Step)) then
        Finished := True
      else
        Inc(Number, Step);
    end;
    psGenerate:
      if not PipelineCall(VM, Callback, [], Value) then
        exit;
    psIterate: begin
      if not Finished then begin
        Value := Current;
        Finished := True;
      end else if not PipelineCall(VM, Callback, [Current], Value) then
        exit;
    end;
    psMap: begin
      if not PipelineData(Input).Pull(Value) then
        exit;
      if not PipelineCall(VM, Callback, [Value], Mapped) then
        exit;
      Value := Mapped;
    end;
    psFilter, psTakeWhile, psDropWhile, psPeek: begin
      if (Stage = psTakeWhile) and Finished then
        exit;
      repeat
        if not PipelineData(Input).Pull(Value) then
          exit;
        if (Stage = psDropWhile) and Finished then
          break;
        if not PipelineCall(VM, Callback, [Value], Mapped) then
          exit;
        if Stage = psPeek then
          break;
        Match := Boolean(Mapped.Data^);
        if Stage = psTakeWhile then begin
          Finished := not Match;
          if Finished then
            exit;
          break;
        end;
        if Stage = psDropWhile then begin
          Finished := not Match;
          if Finished then
            break;
        end else if Match then
          break;
      until False;
    end;
    psSkip, psLimit: begin
      if Stage = psLimit then begin
        if Number = 0 then
          exit;
        Dec(Number);
      end else
        while Number > 0 do begin
          if not PipelineData(Input).Pull(Value) then
            exit;
          Dec(Number);
        end;
      if not PipelineData(Input).Pull(Value) then
        exit;
    end;
    psConcat: begin
      if not Finished then begin
        if PipelineData(Input).Pull(Value) then begin
          if not VM.NativeExecutionActive then
            exit;

          Remember(Value);
          AValue := Value;
          exit(True);
        end;
        PipelineData(Input).Close;
        Finished := True;
      end;
      if not PipelineData(Other).Pull(Value) then
        exit;
    end;
    psFlatMap: begin
      repeat
        if Assigned(Child) then begin
          if PipelineData(Child).Pull(Value) then
            break;
          PipelineData(Child).Close;
          Host.RemoveChild(Child);
          Child := nil;
        end;
        if not PipelineData(Input).Pull(Value) then
          exit;
        if not PipelineCall(VM, Callback, [Value], Mapped) then
          exit;
        if not Assigned(Mapped) or not (Mapped.TargetType is TTopazXTypeArray) then
          raise EArgumentException.Create(TopazMessage(tmFlatMapMustReturnAnArray));
        Child := PipelineFromArray(VM, Mapped);
        Host.AddChild(Child);
        if not PipelineSameElement(PipelineElementType(Child), PipelineElementType(Host)) then
          raise EArgumentException.Create(
              TopazMessage(tmFlatMapReturnedAnArrayWithTheWrong));
        OpenPipeline(Child).Linked := True;
      until False;
    end;
    psDistinct: begin
      repeat
        if not PipelineData(Input).Pull(Value) then
          exit;
        Key := Value.TargetType.ObjectHash(Value);
        Bucket := nil;
        Buckets.FindOnly(Key, Bucket);
        Seen := False;
        for I := 0 to High(Bucket) do
          Seen := Seen or (Bucket[I].Compare(Value) = 0);
        if not Seen then begin
          if ItemCount >= Maximum then
            raise ERangeError.Create(TopazMessage(tmDistinctExceededMaxKeys));
          Mapped := PipelineCopyValue(Value);
          Host.AddChild(Mapped);
          SetLength(Bucket, Length(Bucket) + 1);
          Bucket[High(Bucket)] := Mapped;
          Buckets[Key] := Bucket;
          Inc(ItemCount);
          break;
        end;
      until False;
    end;
    psSorted: begin
      if not Finished then
        PrepareSorted;
      if Index >= ItemCount then
        exit;
      Value := Items[Index];
      Inc(Index);
    end;
    psLines: begin
      if not StreamHandle(VM, Input).ReadLine(Line) then
        exit;
      Value := TTopazXTypeString(VM.BasicTypeByKind(okUnicodeString)).CreateObjectUnicode(Line);
      Value.Collector := VM.GC;
    end;
  end;

  if not VM.NativeExecutionActive then
    exit;
  if not Assigned(Value) or
    (not PipelineElementType(Host).IsAuto and
      not PipelineSameElement(Value.TargetType.WithoutAlias, PipelineElementType(Host))) then
    raise EArgumentException.Create(TopazMessage(tmArrayStreamProducedAValueWithThe));

  Remember(Value);
  AValue := Value;
  Result := True;
end;

function PipelineSource(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject;
  AStage: TTopazPipelineStage): Boolean;
var
  Data: TTopazNativePipelineData;
  Element: TTopazXType;
begin
  Data := PipelineData(AArguments[0]);
  Element := PipelineElementType(AArguments[0]);
  if Data.Initialized then
    raise EInvalidOperation.Create(TopazMessage(tmArrayStreamIsAlreadyInitialized));

  Data.Stage := AStage;
  case AStage of
    psArray: begin
      Data.Input := AArguments[1];
      Data.ExpectedSize := TTopazXTypeArrayData(Data.Input.TypData).Size;
      Data.Host.AddChild(Data.Input);
    end;
    psRange: begin
      Data.Number := TTopazXTypeInteger(AArguments[1].TargetType).AsLongInteger(AArguments[1]);
      Data.Boundary := TTopazXTypeInteger(AArguments[2].TargetType).AsLongInteger(AArguments[2]);
      Data.Step := 1;
      if Length(AArguments) > 3 then
        Data.Step := TTopazXTypeInteger(AArguments[3].TargetType).AsLongInteger(AArguments[3]);
      if Data.Step = 0 then
        raise EArgumentException.Create(TopazMessage(tmRangeStepMustNotBeZero));
    end;
    psGenerate, psIterate: begin
      Data.Callback := AArguments[High(AArguments)];
      CheckPipelineCallback(Data.Callback, Element, Element, Ord(AStage = psIterate));
      Data.Host.AddChild(Data.Callback);
      if AStage = psIterate then
        Data.Remember(PipelineCopyValue(AArguments[1]));
    end;
    psLines: begin
      StreamHandle(AVM, AArguments[1]);
      Data.Input := AArguments[1];
      Data.LeaveOpen := (Length(AArguments) = 2) or Boolean(AArguments[2].Data^);
      Data.LineHandle := StreamHandle(AVM, Data.Input);
      Data.LineHandle.AddReference;
      Data.Host.AddChild(Data.Input);
    end;
  end;
  Data.Initialized := True;
  AResult := AArguments[0];
  Result := True;
end;

function PipelineLinkCore(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject;
  AStage: TTopazPipelineStage): Boolean;
var
  VM: TTopazXVirtualMachine;
  Source, Data, OtherData: TTopazNativePipelineData;
  Target, Element, ReturnType: TTopazXType;
  Amount: Int64;
begin
  VM := TTopazXVirtualMachine(AVM);
  Source := OpenPipeline(AArguments[0]);
  Target := AArguments[0].TargetType;
  Element := PipelineElementType(AArguments[0]);
  Amount := 0;
  OtherData := nil;
  case AStage of
    psSkip, psLimit, psSorted, psDistinct: begin
      Amount := High(SizeInt);
      if Length(AArguments) > 1 then
        Amount := TTopazXTypeInteger(AArguments[1].TargetType).AsLongInteger(AArguments[1]);
      if (Amount < 0) or (Amount > High(SizeInt)) then
        raise EArgumentException.Create(
            TopazMessage(tmArrayCountMustBeNonnegativeAndAddressable));
    end;
    psConcat: begin
      OtherData := OpenPipeline(AArguments[1]);
      if not PipelineSameElement(PipelineElementType(AArguments[1]), Element) then
        raise EArgumentException.Create(TopazMessage(tmConcatRequiresTheSameElementType));
      if Source = OtherData then
        raise EArgumentException.Create(
            TopazMessage(tmAnArrayStreamCannotConcatenateItself));
    end;
  else
    ReturnType := VM.BasicTypeByKind(okBoolean);
    case AStage of
      psMap: begin
        ReturnType := TTopazXType(PipelineFunction(AArguments[1]).Prototype.ReturnXType);
        if not Assigned(ReturnType) then
          raise EArgumentException.Create(TopazMessage(tmMapCallbackMustReturnAValue));
        ReturnType := ReturnType.WithoutAlias;
        if ReturnType <> Element then
          Target := PipelineTypeFor(VM, ReturnType);
      end;
      psPeek: ReturnType := nil;
      psFlatMap: begin
        ReturnType := TTopazXType(PipelineFunction(AArguments[1]).Prototype.ReturnXType);
        if not Assigned(ReturnType) or
          not (ReturnType.WithoutAlias is TTopazXTypeArray) then
          raise EArgumentException.Create(
              TopazMessage(tmFlatMapCallbackMustDeclareAnArrayReturn));
        Target := ArrayStreamType(VM, TTopazXTypeArray(ReturnType.WithoutAlias));
      end;
    end;
    CheckPipelineCallback(AArguments[1], Element, ReturnType, 1);
  end;

  AResult := TTopazXObject.New(VM, Target);
  VM.GC.AddRoot(AResult);
  try
    Data := PipelineData(AResult);
    Data.Initialized := True;
    Data.Stage := AStage;
    Data.Input := AArguments[0];
    Data.Host.AddChild(Data.Input);
    case AStage of
      psSkip, psLimit: Data.Number := Amount;
      psSorted, psDistinct: begin
        Data.Maximum := Amount;
        if AStage = psDistinct then
          Data.Buckets := TTopazPipelineBuckets.Create;
      end;
      psConcat: begin
        Data.Other := AArguments[1];
        Data.Host.AddChild(Data.Other);
        OtherData.Linked := True;
      end;
    else
      Data.Callback := AArguments[1];
      Data.Host.AddChild(Data.Callback);
    end;
    Source.Linked := True;
  finally
    VM.GC.RemoveRoot(AResult);
  end;
  Result := True;
end;

function PipelineEvaluateCore(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject;
  AMode: TTopazPipelineTerminal): Boolean;
var
  VM: TTopazXVirtualMachine;
  Data: TTopazNativePipelineData;
  Element, OutputType: TTopazXType;
  Value, Mapped, Accumulator, Output, Callback: TTopazXObject;
  Count, IntegerSum: Int64;
  NaturalSum, Natural: QWord;
  FloatSum, Compensation, Number, Total, Mean: Double;
  Found, Match, Answer: Boolean;
  Roots: TTopazXCollectableObject;

  procedure SetAccumulator(AValue: TTopazXObject);
  begin
    if Accumulator = AValue then
      exit;

    Roots.AddChild(AValue);
    if Assigned(Accumulator) then
      Roots.RemoveChild(Accumulator);
    Accumulator := AValue;
  end;

begin
  VM := TTopazXVirtualMachine(AVM);
  Data := OpenPipeline(AArguments[0]);
  Element := PipelineElementType(AArguments[0]);
  if AMode in [ptFirst, ptMin, ptMax, ptTryReduce, ptAverage] then begin
    Value := AArguments[High(AArguments)];
    if Value.ObjectKind <> okReference then
      raise EArgumentException.Create(TopazMessage(tmTryTerminalOutputMustUseRefVariable));
    OutputType := Element;
    if AMode = ptAverage then
      OutputType := VM.BasicTypeByKind(okDouble);
    if TTopazXVariable(Value.Data).Typ.WithoutAlias <> OutputType.WithoutAlias then
      raise EArgumentException.Create(TopazMessage(tmTryTerminalOutputHasTheWrongType));
  end;
  Callback := nil;
  Output := nil;
  Accumulator := nil;
  if AMode in [ptForEach, ptAny, ptAll, ptNone, ptReduce, ptTryReduce] then begin
    Callback := AArguments[1 + Ord(AMode = ptReduce)];
    case AMode of
      ptForEach: CheckPipelineCallback(Callback, Element, nil, 1);
      ptReduce, ptTryReduce: CheckPipelineCallback(Callback, Element, Element, 2);
    else
      CheckPipelineCallback(Callback, Element, VM.BasicTypeByKind(okBoolean), 1);
    end;
  end;

  Roots := TTopazXCollectableObject.Create;
  Roots.Collector := VM.GC;
  VM.GC.AddRoot(Roots);
  Roots.AddChild(AArguments[0]);
  Data.Evaluating := True;
  try
    Count := 0;
    IntegerSum := 0;
    NaturalSum := 0;
    FloatSum := 0;
    Compensation := 0;
    Mean := 0;
    Found := False;
    Answer := AMode in [ptAll, ptNone];
    if AMode = ptArray then begin
      Output := TTopazXObject.New(VM,
        TTopazXTypeNativeArrayOperations(AArguments[0].TargetType).FArrayType);
      Roots.AddChild(Output);
    end;
    if AMode = ptReduce then
      SetAccumulator(PipelineCopyValue(AArguments[1]));

    while Data.Pull(Value) do begin
      Count := TopazCheckedAdd(Count, 1);
      case AMode of
        ptForEach, ptAny, ptAll, ptNone: begin
          if not PipelineCall(VM, Callback, [Value], Mapped) then
            break;
          if AMode <> ptForEach then begin
            Match := Boolean(Mapped.Data^);
            if ((AMode = ptAny) and Match) or
              ((AMode = ptAll) and not Match) or
              ((AMode = ptNone) and Match) then begin
              Answer := AMode = ptAny;
              break;
            end;
          end;
        end;
        ptArray: TTopazXTypeArrayData(Output.TypData).Add(PipelineCopyValue(Value));
        ptFirst: begin
          SetAccumulator(PipelineCopyValue(Value));
          Found := True;
          break;
        end;
        ptMin, ptMax: begin
          if not Found or
            ((AMode = ptMin) and (Value.Compare(Accumulator) < 0)) or
            ((AMode = ptMax) and (Value.Compare(Accumulator) > 0)) then
            SetAccumulator(PipelineCopyValue(Value));
          Found := True;
        end;
        ptReduce, ptTryReduce: begin
          if not Assigned(Accumulator) then
            SetAccumulator(PipelineCopyValue(Value))
          else begin
            if not PipelineCall(VM, Callback, [Accumulator, Value], Mapped) then
              break;
            SetAccumulator(Mapped);
          end;
          Found := True;
        end;
        ptSum, ptAverage: begin
          if Element.Kind in [okShortInt, okSmallInt, okLongInt, okInt64] then begin
            if AMode = ptSum then
              IntegerSum := TopazCheckedAdd(IntegerSum,
                TTopazXTypeInteger(Element).AsLongInteger(Value));
            Number := TTopazXTypeInteger(Element).AsLongInteger(Value);
          end else if Element.Kind in [okByte, okWord, okLongWord, okQWord] then begin
            Natural := TTopazXTypeNatural(Element).AsLongNatural(Value);
            if AMode = ptSum then begin
              if Natural > High(QWord) - NaturalSum then
                raise ERangeError.Create(TopazMessage(tmUnsignedArraySumOverflow));
              Inc(NaturalSum, Natural);
            end;
            Number := Natural;
          end else if (Element.Kind = okCurrency) and (AMode = ptSum) then begin
            IntegerSum := TopazCheckedAdd(IntegerSum, PInt64(Value.Data)^);
            Number := 0;
          end else
            Number := TTopazXTypeFloat(Element).AsDouble(Value);
          if IsNan(Number) or IsInfinite(Number) then
            raise EArgumentException.Create(
                TopazMessage(tmNumericArrayAggregatesRequireFiniteValues));
          if AMode = ptAverage then begin
            Mean := Mean * (1 - 1 / Count) + Number / Count;
            if IsNan(Mean) or IsInfinite(Mean) then
              raise ERangeError.Create(TopazMessage(tmFloatingArrayAverageOverflow));
          end
          else if Element.Kind in [okSingle, okDouble] then begin
            Total := FloatSum + Number;
            if IsInfinite(Total) then
              raise ERangeError.Create(TopazMessage(tmFloatingArraySumOverflow));
            if Abs(FloatSum) >= Abs(Number) then
              Compensation := Compensation + ((FloatSum - Total) + Number)
            else
              Compensation := Compensation + ((Number - Total) + FloatSum);
            FloatSum := Total;
          end;
          Found := True;
        end;
      end;
    end;

    if not VM.NativeExecutionActive then
      exit(True);

    case AMode of
      ptCount: AResult := TTopazXObject(NewInteger(VM, Count));
      ptArray: AResult := Output;
      ptAny, ptAll, ptNone: AResult := TTopazXObject(VM.CreateObjectBoolean(Answer));
      ptSum:
        if Element.Kind in [okShortInt, okSmallInt, okLongInt, okInt64] then
          AResult := TTopazXObject(NewInteger(VM, IntegerSum))
        else if Element.Kind in [okByte, okWord, okLongWord, okQWord] then
          AResult := TTopazXObject(NewNatural(VM, NaturalSum))
        else if Element.Kind = okCurrency then begin
          AResult := TTopazXObject.New(VM, Element);
          PInt64(AResult.Data)^ := IntegerSum;
        end
        else begin
          Total := FloatSum + Compensation;
          if IsNan(Total) or IsInfinite(Total) then
            raise ERangeError.Create(TopazMessage(tmFloatingArraySumOverflow));
          AResult := TTopazXObject(NewDouble(VM, Total));
        end;
      ptReduce: AResult := Accumulator;
      ptFirst, ptMin, ptMax, ptTryReduce, ptAverage: begin
        if Found then begin
          if AMode = ptAverage then
            SetAccumulator(TTopazXObject(NewDouble(VM, Mean)));
          TTopazXVariable(AArguments[High(AArguments)].Data).Assign(Accumulator);
        end;
        AResult := TTopazXObject(VM.CreateObjectBoolean(Found));
      end;
    end;
    Result := True;
  finally
    Data.Close;
    VM.GC.RemoveRoot(Roots);
  end;
end;

function PipelineEvaluate(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject;
  AMode: TTopazPipelineTerminal): Boolean;
var
  VM: TTopazXVirtualMachine;
  Source: TTopazXObject;
  Args: TTopazXObjectArray;
  OwnSource: Boolean;
  Roots: TTopazXCollectableObject;
begin
  VM := TTopazXVirtualMachine(AVM);
  Source := AArguments[0];
  OwnSource := Source.TargetType is TTopazXTypeArray;
  if OwnSource then
    Source := PipelineFromArray(VM, Source);
  Roots := TTopazXCollectableObject.Create;
  Roots.Collector := VM.GC;
  VM.GC.AddRoot(Roots);
  Roots.AddChild(Source);
  try
    Args := Copy(AArguments, 0, Length(AArguments));
    Args[0] := Source;
    Result := PipelineEvaluateCore(AVM, Args, AResult, AMode);
  finally
    if OwnSource then
      PipelineData(Source).Close;
    VM.GC.RemoveRoot(Roots);
  end;
end;

function PipelineLink(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject;
  AStage: TTopazPipelineStage): Boolean;
var
  VM: TTopazXVirtualMachine;
  Source, Other, Linked: TTopazXObject;
  Args: TTopazXObjectArray;
  Eager, OwnOther: Boolean;
  Roots: TTopazXCollectableObject;
begin
  VM := TTopazXVirtualMachine(AVM);
  Source := AArguments[0];
  Eager := Source.TargetType is TTopazXTypeArray;
  if Eager then
    Source := PipelineFromArray(VM, Source);
  Other := nil;
  Linked := nil;
  OwnOther := False;
  Roots := TTopazXCollectableObject.Create;
  Roots.Collector := VM.GC;
  VM.GC.AddRoot(Roots);
  Roots.AddChild(Source);
  try
    Args := Copy(AArguments, 0, Length(AArguments));
    Args[0] := Source;
    if AStage = psConcat then begin
      Other := Args[1];
      OwnOther := Other.TargetType is TTopazXTypeArray;
      if OwnOther then
        Other := PipelineFromArray(VM, Other);
      Roots.AddChild(Other);
      Args[1] := Other;
    end;
    Result := PipelineLinkCore(AVM, Args, Linked, AStage);
    if not Eager then begin
      AResult := Linked;
      exit;
    end;

    Roots.AddChild(Linked);
    try
      Result := PipelineEvaluateCore(AVM, [Linked], AResult, ptArray);
    finally
      PipelineData(Linked).Close;
    end;
  finally
    if Eager then
      PipelineData(Source).Close;
    if Assigned(Other) then begin
      if OwnOther and not Assigned(Linked) then
        PipelineData(Other).Close;
    end;
    VM.GC.RemoveRoot(Roots);
  end;
end;

function ArrayStream(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  AResult := PipelineFromArray(TTopazXVirtualMachine(AVM), AArguments[0]);
  Result := True;
end;

function NewStreamSource(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject;
  AStage: TTopazPipelineStage; AElement: TTopazXType): Boolean;
var
  VM: TTopazXVirtualMachine;
  Source: TTopazXObject;
  Args: TTopazXObjectArray;
begin
  VM := TTopazXVirtualMachine(AVM);
  Source := TTopazXObject.New(VM, PipelineTypeFor(VM, AElement));
  VM.GC.AddRoot(Source);
  try
    Args := Copy(AArguments, 0, Length(AArguments));
    Insert(Source, Args, 0);
    Result := PipelineSource(AVM, Args, AResult, AStage);
  finally
    VM.GC.RemoveRoot(Source);
  end;
end;

function PipelineRange(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := NewStreamSource(AVM, AArguments, AResult, psRange,
    TTopazXVirtualMachine(AVM).BasicTypeByKind(okInt64));
end;

function PipelineGenerate(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := NewStreamSource(AVM, AArguments, AResult, psGenerate,
    TTopazXType(PipelineFunction(AArguments[0]).Prototype.ReturnXType));
end;

function PipelineIterate(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine;
  Element: TTopazXType;
  Seed: TTopazXObject;
  Args: TTopazXObjectArray;
begin
  VM := TTopazXVirtualMachine(AVM);
  Element := TTopazXType(PipelineFunction(AArguments[1]).Prototype.ReturnXType);
  if not Assigned(Element) then
    raise EArgumentException.Create(TopazMessage(tmIterateCallbackMustReturnAValue));

  Seed := AArguments[0];
  if Seed.TargetType.WithoutAlias <> Element.WithoutAlias then
    if not Seed.PerformCast(Element, Seed) then
      raise EArgumentException.Create(
          TopazMessage(tmIterateSeedIsIncompatibleWithItsCallback));
  VM.GC.AddRoot(Seed);
  try
    Args := Copy(AArguments, 0, Length(AArguments));
    Args[0] := Seed;
    Result := NewStreamSource(AVM, Args, AResult, psIterate, Element);
  finally
    VM.GC.RemoveRoot(Seed);
  end;
end;

function TextReaderLines(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := NewStreamSource(AVM, AArguments, AResult, psLines,
    TTopazXVirtualMachine(AVM).BasicTypeByKind(okUnicodeString));
end;

function PipelineClose(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  Data: TTopazNativePipelineData;
begin
  Data := PipelineData(AArguments[0]);
  if not Data.Closed then
    OpenPipeline(AArguments[0]).Close;
  Result := True;
end;

function PipelineMap(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := PipelineLink(AVM, AArguments, AResult, psMap);
end;

function PipelineFilter(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := PipelineLink(AVM, AArguments, AResult, psFilter);
end;

function PipelinePeek(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := PipelineLink(AVM, AArguments, AResult, psPeek);
end;

function PipelineSkip(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := PipelineLink(AVM, AArguments, AResult, psSkip);
end;

function PipelineLimit(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := PipelineLink(AVM, AArguments, AResult, psLimit);
end;

function PipelineTakeWhile(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := PipelineLink(AVM, AArguments, AResult, psTakeWhile);
end;

function PipelineDropWhile(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := PipelineLink(AVM, AArguments, AResult, psDropWhile);
end;

function PipelineConcat(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := PipelineLink(AVM, AArguments, AResult, psConcat);
end;

function PipelineFlatMap(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := PipelineLink(AVM, AArguments, AResult, psFlatMap);
end;

function PipelineDistinct(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := PipelineLink(AVM, AArguments, AResult, psDistinct);
end;

function PipelineSorted(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := PipelineLink(AVM, AArguments, AResult, psSorted);
end;

function PipelineCount(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := PipelineEvaluate(AVM, AArguments, AResult, ptCount);
end;

function PipelineForEach(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := PipelineEvaluate(AVM, AArguments, AResult, ptForEach);
end;

function PipelineAny(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := PipelineEvaluate(AVM, AArguments, AResult, ptAny);
end;

function PipelineAll(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := PipelineEvaluate(AVM, AArguments, AResult, ptAll);
end;

function PipelineNone(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := PipelineEvaluate(AVM, AArguments, AResult, ptNone);
end;

function PipelineToArray(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := PipelineEvaluate(AVM, AArguments, AResult, ptArray);
end;

function PipelineSum(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine;
  Source, Value: TTopazXObject;
  Data: TTopazXTypeArrayData;
  Element: TTopazXType;
  Roots: TTopazXCollectableObject;
  I, ExpectedSize: SizeInt;
  IntegerSum: Int64;
begin
  VM := TTopazXVirtualMachine(AVM);
  Source := AArguments[0];
  if (Source.TargetType is TTopazXTypeArray) and
     (PipelineElementType(Source) = VM.BasicTypeByKind(okLongInt)) then begin
    Element := PipelineElementType(Source);
    Data := TTopazXTypeArrayData(Source.TypData);
    ExpectedSize := Data.Size;
    IntegerSum := 0;
    Roots := TTopazXCollectableObject.Create;
    Roots.Collector := VM.GC;
    VM.GC.AddRoot(Roots);
    Roots.AddChild(Source);
    try
      I := 0;
      while VM.NativeExecutionActive do begin
        if (I and 1023) = 1023 then begin
          VM.CheckNativeExecution;
          if not VM.NativeExecutionActive then
            break;
        end;
        Data := TTopazXTypeArrayData(Source.TypData);
        if Data.Size <> ExpectedSize then
          raise EInvalidOperation.Create(
              TopazMessage(tmSourceArrayChangedSizeDuringTraversal));
        if I >= ExpectedSize then
          break;
        Value := Data[I];
        if not Assigned(Value) or
           ((Value.Typ <> Element) and
            (Value.TargetType.WithoutAlias <> Element)) then
          raise EArgumentException.Create(
            TopazMessage(tmArrayStreamProducedAValueWithThe));
        IntegerSum := TopazCheckedAdd(IntegerSum, PLongInt(Value.Data)^);
        Inc(I);
      end;
      if VM.NativeExecutionActive then
        AResult := TTopazXObject(NewInteger(VM, IntegerSum));
      Result := True;
    finally
      VM.GC.RemoveRoot(Roots);
    end;
    exit;
  end;
  Result := PipelineEvaluate(AVM, AArguments, AResult, ptSum);
end;

function PipelineReduce(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := PipelineEvaluate(AVM, AArguments, AResult, ptReduce);
end;

function PipelineFirst(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := PipelineEvaluate(AVM, AArguments, AResult, ptFirst);
end;

function PipelineMin(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := PipelineEvaluate(AVM, AArguments, AResult, ptMin);
end;

function PipelineMax(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := PipelineEvaluate(AVM, AArguments, AResult, ptMax);
end;

function PipelineTryReduce(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := PipelineEvaluate(AVM, AArguments, AResult, ptTryReduce);
end;

function PipelineAverage(AVM: TTopazVirtualMachineBase; AArguments: TTopazXObjectArray;
  var AResult: TTopazXObject): Boolean;
begin
  Result := PipelineEvaluate(AVM, AArguments, AResult, ptAverage);
end;

{ TTopazXTypeNativeArrayOperations }

constructor TTopazXTypeNativeArrayOperations.Create(AVM: TTopazXVirtualMachine;
  AArrayType: TTopazXTypeArray; ALazy: Boolean);
begin
  inherited Create;

  FVM := AVM;
  FArrayType := AArrayType;
  FElementType := AArrayType.ArrayType.WithoutAlias;
  FLazy := ALazy;
  if ALazy then begin
    FCustomName := '!ARRAYSTREAM(' + AArrayType.Name + ')';
    FSourceName := 'ArrayStream';
  end else begin
    FCustomName := '!ARRAYMETHODS(' + AArrayType.Name + ')';
    FSourceName := 'Array';
  end;
end;

function TTopazXTypeNativeArrayOperations.DefaultValue: TTopazXObject;
begin
  Result := TTopazXObject.New(VM, Self);
end;

procedure TTopazXTypeNativeArrayOperations.InitializeObject(AObject: TTopazXObject);
begin
  inherited InitializeObject(AObject);

  AObject.TypData := TTopazNativePipelineData.Create(AObject);
end;

procedure TTopazXTypeNativeArrayOperations.FinalizeObject(AObject: TTopazXObject);
begin
  AObject.TypData.Free;
  AObject.TypData := nil;

  inherited FinalizeObject(AObject);
end;

procedure TTopazXTypeNativeArrayOperations.Setup;
var
  I, B, D, A, Predicate, Consumer, Reducer, SequenceType, SumType: TTopazXType;

  function CallbackType(AReturn: TTopazXType; ACount: SizeInt): TTopazXType;
  var
    Proto: TTopazFunctionPrototype;
    P: SizeInt;
  begin
    Proto := TTopazFunctionPrototype.Create([], AReturn);
    for P := 0 to ACount - 1 do
      Proto.AddParam('Value' + IntToStr(P + 1),
        TTopazFunctionPrototypeParamProperty.Create(FElementType, prfDefault));
    Proto.UpdateHash;
    VM.AddEventType('', Proto);
    Result := TTopazXType(VM.GetGlobalType(
      Hash('EVENT(' + IntToHex(Proto.HashCache) + ')')));
  end;

  procedure TryMethod(const AName: UnicodeString;
    ACode: TTopazXFunctionOverloadCodePtr; AOutput: TTopazXType;
    AReducer: Boolean = False);
  var
    Proto: TTopazFunctionPrototype;
    Method: TTopazXFunction;
  begin
    if AReducer then
      NativeMethod(Self, AName, ACode, B, ['Reducer', 'Value'], [Reducer, AOutput])
    else
      NativeMethod(Self, AName, ACode, B, ['Value'], [AOutput]);
    Method := Methods[Methods.GetMethodIndex(Hash(TopazUpperCase(AName)))];
    Proto := Method.Overloads[0].Prototype;
    Proto.Params.Properties[High(Proto.Params.Properties)].RefType := prfRef;
    Proto.UpdateHash;
    Method.Overloads[0].Prototype := Proto;
  end;

begin
  inherited Setup;

  I := VM.BasicTypeByKind(okInt64);
  B := VM.BasicTypeByKind(okBoolean);
  D := VM.BasicTypeByKind(okDouble);
  A := VM.BasicTypeByKind(okAuto);
  Predicate := CallbackType(B, 1);
  Consumer := CallbackType(nil, 1);
  Reducer := CallbackType(FElementType, 2);
  SequenceType := FArrayType;
  if FLazy then
    SequenceType := Self
  else
    NativeMethod(Self, 'Stream', @ArrayStream, ArrayStreamType(VM, FArrayType), [], []);

  NativeMethod(Self, 'Map', @PipelineMap, A, ['Mapper'], [A]);
  NativeMethod(Self, 'Filter', @PipelineFilter, SequenceType, ['Predicate'], [Predicate]);
  NativeMethod(Self, 'Peek', @PipelinePeek, SequenceType, ['Action'], [Consumer]);
  NativeMethod(Self, 'Skip', @PipelineSkip, SequenceType, ['Count'], [I]);
  NativeMethod(Self, 'Take', @PipelineLimit, SequenceType, ['Count'], [I]);
  NativeMethod(Self, 'Limit', @PipelineLimit, SequenceType, ['Count'], [I]);
  NativeMethod(Self, 'TakeWhile', @PipelineTakeWhile, SequenceType, ['Predicate'], [Predicate]);
  NativeMethod(Self, 'DropWhile', @PipelineDropWhile, SequenceType, ['Predicate'], [Predicate]);
  NativeMethod(Self, 'Concat', @PipelineConcat, SequenceType, ['Other'], [A]);
  NativeMethod(Self, 'FlatMap', @PipelineFlatMap, A, ['Mapper'], [A]);
  NativeMethod(Self, 'Distinct', @PipelineDistinct, SequenceType, [], []);
  NativeMethod(Self, 'Distinct', @PipelineDistinct, SequenceType, ['MaxKeys'], [I]);
  NativeMethod(Self, 'Sorted', @PipelineSorted, SequenceType, [], []);
  NativeMethod(Self, 'Sorted', @PipelineSorted, SequenceType, ['MaxElements'], [I]);

  NativeMethod(Self, 'Count', @PipelineCount, I, [], []);
  NativeMethod(Self, 'ForEach', @PipelineForEach, nil, ['Action'], [Consumer]);
  NativeMethod(Self, 'AnyMatch', @PipelineAny, B, ['Predicate'], [Predicate]);
  NativeMethod(Self, 'AllMatch', @PipelineAll, B, ['Predicate'], [Predicate]);
  NativeMethod(Self, 'NoneMatch', @PipelineNone, B, ['Predicate'], [Predicate]);
  NativeMethod(Self, 'ToArray', @PipelineToArray, FArrayType, [], []);
  NativeMethod(Self, 'Reduce', @PipelineReduce, FElementType,
    ['Identity', 'Reducer'], [FElementType, Reducer]);
  TryMethod('TryFirst', @PipelineFirst, FElementType);
  TryMethod('TryMin', @PipelineMin, FElementType);
  TryMethod('TryMax', @PipelineMax, FElementType);
  TryMethod('TryReduce', @PipelineTryReduce, FElementType, True);
  if FElementType.Kind in [okByte, okWord, okLongWord, okQWord,
    okShortInt, okSmallInt, okLongInt, okInt64, okSingle, okDouble, okCurrency] then begin
    SumType := I;
    case FElementType.Kind of
      okByte, okWord, okLongWord, okQWord: SumType := VM.BasicTypeByKind(okQWord);
      okSingle, okDouble: SumType := D;
      okCurrency: SumType := FElementType;
    end;
    NativeMethod(Self, 'Sum', @PipelineSum, SumType, [], []);
    TryMethod('TryAverage', @PipelineAverage, D);
  end;
  if FLazy then
    NativeMethod(Self, 'Close', @PipelineClose, nil, [], []);
end;

function CreateArrayOperations(AVM: TTopazVirtualMachineBase;
  AArrayType: Pointer): Pointer;
var
  Operations: TTopazXTypeNativeArrayOperations;
begin
  Operations := TTopazXTypeNativeArrayOperations.Create(
    TTopazXVirtualMachine(AVM), TTopazXTypeArray(AArrayType), False);
  try
    Operations.Setup;
  except
    Operations.Free;
    raise;
  end;
  Result := Operations;
end;

procedure RegisterArrayStreams(AVM: TTopazVirtualMachineBase);
var
  VM: TTopazXVirtualMachine absolute AVM;
  I, A, RangeType: TTopazXType;
begin
  I := VM.BasicTypeByKind(okInt64);
  A := VM.BasicTypeByKind(okAuto);
  RangeType := PipelineTypeFor(VM, I);
  SysAddFunc(AVM, 'CORE.STREAMS', 'Range', @PipelineRange,
    ['Start', 'EndExclusive'], [I, I], RangeType);
  SysAddFunc(AVM, 'CORE.STREAMS', 'Range', @PipelineRange,
    ['Start', 'EndExclusive', 'Step'], [I, I, I], RangeType);
  SysAddFunc(AVM, 'CORE.STREAMS', 'Generate', @PipelineGenerate, ['Supplier'], [A], A);
  SysAddFunc(AVM, 'CORE.STREAMS', 'Iterate', @PipelineIterate, ['Seed', 'Next'], [A, A], A);
end;
