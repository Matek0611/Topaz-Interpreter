{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

function GPUArrayData(AObject: TTopazXObject): TTopazXTypeArrayData;
var
  ObjectType: TTopazXType;
begin
  ObjectType := AObject.Typ.WithoutAlias;
  if ObjectType.CurrentKind <> okArray then
    raise ETopazRuntimeError.Create(recInvalidOperation,
      [TopazMessage(tmGPUMathFunctionsRequireTypedVectorOr)]);
  Result := TTopazXTypeArrayData(AObject.TypData);
end;

function GPUArrayElementType(AObject: TTopazXObject): TTopazXType;
begin
  Result := TTopazXTypeArray(AObject.Typ.WithoutAlias).ArrayType;
end;

function GPUArrayDeclaredLength(AObject: TTopazXObject): SizeInt;
var
  TypeName: UnicodeString;
begin
  Result := 0;
  TypeName := TopazUpperCase(AObject.Typ.Name);
  case TypeName of
    'INTEGER2', 'SINGLE2', 'DOUBLE2': Result := 2;
    'INTEGER3', 'SINGLE3', 'DOUBLE3': Result := 3;
    'INTEGER4', 'SINGLE4', 'DOUBLE4': Result := 4;
    'INTEGER2X2', 'SINGLE2X2', 'DOUBLE2X2': Result := 4;
    'INTEGER3X3', 'SINGLE3X3', 'DOUBLE3X3': Result := 9;
    'INTEGER4X4', 'SINGLE4X4', 'DOUBLE4X4': Result := 16;
  end;
end;

function GPUReadInteger(AObject: TTopazXObject): LongInt;
var
  ObjectType: TTopazXType;
  Data: Pointer;
  MustFree: Boolean;
begin
  ObjectType := AObject.Typ.WithoutAlias;
  Data := ObjectType.GetExternalPointer(AObject, MustFree);
  try
    case ObjectType.CurrentKind of
      okByte: Result := PByte(Data)^;
      okShortInt: Result := PShortInt(Data)^;
      okWord: Result := PWord(Data)^;
      okSmallInt: Result := PSmallInt(Data)^;
      okLongWord: Result := LongInt(PLongWord(Data)^);
      okLongInt: Result := PLongInt(Data)^;
      else
        raise ETopazRuntimeError.Create(recInvalidOperation,
          [TopazMessage(tmGPUIntegerMathRequiresIntegerElements)]);
    end;
  finally
    if MustFree then
      FreeMem(Data);
  end;
end;

function GPUReadNumber(AObject: TTopazXObject): Double;
var
  ObjectType: TTopazXType;
  Data: Pointer;
  MustFree: Boolean;
begin
  ObjectType := AObject.Typ.WithoutAlias;
  Data := ObjectType.GetExternalPointer(AObject, MustFree);
  try
    case ObjectType.CurrentKind of
      okByte: Result := PByte(Data)^;
      okShortInt: Result := PShortInt(Data)^;
      okWord: Result := PWord(Data)^;
      okSmallInt: Result := PSmallInt(Data)^;
      okLongWord: Result := PLongWord(Data)^;
      okLongInt: Result := PLongInt(Data)^;
      okSingle: Result := PSingle(Data)^;
      okDouble: Result := PDouble(Data)^;
      else
        raise ETopazRuntimeError.Create(recInvalidOperation,
          [TopazMessage(tmGPUMathFunctionsRequireIntegerOrFloating)]);
    end;
  finally
    if MustFree then
      FreeMem(Data);
  end;
end;

procedure GPUWriteNumber(AObject: TTopazXObject; AInteger: LongInt;
  AFloat: Double);
begin
  case AObject.Typ.WithoutAlias.CurrentKind of
    okByte: PByte(AObject.Data)^ := Byte(AInteger);
    okShortInt: PShortInt(AObject.Data)^ := ShortInt(AInteger);
    okWord: PWord(AObject.Data)^ := Word(AInteger);
    okSmallInt: PSmallInt(AObject.Data)^ := SmallInt(AInteger);
    okLongWord: PLongWord(AObject.Data)^ := LongWord(AInteger);
    okLongInt: PLongInt(AObject.Data)^ := AInteger;
    okSingle: PSingle(AObject.Data)^ := Single(AFloat);
    okDouble: PDouble(AObject.Data)^ := AFloat;
    else
      raise ETopazRuntimeError.Create(recInvalidOperation,
        [TopazMessage(tmGPUMathFunctionsRequireIntegerOrFloating)]);
  end;
end;

function GPUArrayDot(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine absolute AVM;
  LeftData, RightData: TTopazXTypeArrayData;
  ElementType: TTopazXType;
  I: SizeInt;
  IntegerSum: LongWord;
  FloatSum: Double;
  LeftValue, RightValue: Double;
begin
  Result := False;
  if Length(AArguments) <> 2 then
    raise ETopazRuntimeError.Create(recInvalidOperation, []);
  LeftData := GPUArrayData(AArguments[0]);
  RightData := GPUArrayData(AArguments[1]);
  if (LeftData.Size <> RightData.Size) or
     not (LeftData.Size in [2, 3, 4]) then
    raise ETopazRuntimeError.Create(recInvalidOperation,
      [TopazMessage(tmDotRequiresMatchingVectorsOfSize2)]);
  if ((GPUArrayDeclaredLength(AArguments[0]) > 0) and
      (LeftData.Size <> GPUArrayDeclaredLength(AArguments[0]))) or
     ((GPUArrayDeclaredLength(AArguments[1]) > 0) and
      (RightData.Size <> GPUArrayDeclaredLength(AArguments[1]))) then
    raise ETopazRuntimeError.Create(recInvalidOperation,
      [TopazMessage(tmVectorSizeDoesNotMatchItsCore)]);
  ElementType := GPUArrayElementType(AArguments[0]);
  if ElementType.CurrentKind = okLongInt then begin
    IntegerSum := 0;
    for I := 0 to LeftData.Size - 1 do
      IntegerSum := LongWord((QWord(IntegerSum) +
        QWord(Int64(GPUReadInteger(LeftData[I])) *
          Int64(GPUReadInteger(RightData[I])))) and High(LongWord));
    AResult := TTopazXObject.New(VM, ElementType);
    PLongInt(AResult.Data)^ := LongInt(IntegerSum);
  end else begin
    FloatSum := 0;
    for I := 0 to LeftData.Size - 1 do begin
      LeftValue := GPUReadNumber(LeftData[I]);
      RightValue := GPUReadNumber(RightData[I]);
      FloatSum += LeftValue * RightValue;
    end;
    AResult := TTopazXObject.New(VM, ElementType);
    GPUWriteNumber(AResult, 0, FloatSum);
  end;
  Result := True;
end;

function GPUArrayCross(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine absolute AVM;
  LeftData, RightData, ResultData: TTopazXTypeArrayData;
  ElementType: TTopazXType;
  A, B, C: array[0..2] of Double;
  IntegerA, IntegerB: array[0..2] of LongInt;
  I: SizeInt;
begin
  Result := False;
  if Length(AArguments) <> 2 then
    raise ETopazRuntimeError.Create(recInvalidOperation, []);
  LeftData := GPUArrayData(AArguments[0]);
  RightData := GPUArrayData(AArguments[1]);
  if (LeftData.Size <> 3) or (RightData.Size <> 3) then
    raise ETopazRuntimeError.Create(recInvalidOperation,
      [TopazMessage(tmCrossRequiresTwo3DimensionalVectors)]);
  if ((GPUArrayDeclaredLength(AArguments[0]) > 0) and
      (LeftData.Size <> GPUArrayDeclaredLength(AArguments[0]))) or
     ((GPUArrayDeclaredLength(AArguments[1]) > 0) and
      (RightData.Size <> GPUArrayDeclaredLength(AArguments[1]))) then
    raise ETopazRuntimeError.Create(recInvalidOperation,
      [TopazMessage(tmVectorSizeDoesNotMatchItsCore)]);
  ElementType := GPUArrayElementType(AArguments[0]);
  for I := 0 to 2 do begin
    A[I] := GPUReadNumber(LeftData[I]);
    B[I] := GPUReadNumber(RightData[I]);
    if ElementType.CurrentKind = okLongInt then begin
      IntegerA[I] := GPUReadInteger(LeftData[I]);
      IntegerB[I] := GPUReadInteger(RightData[I]);
    end;
  end;
  C[0] := A[1] * B[2] - A[2] * B[1];
  C[1] := A[2] * B[0] - A[0] * B[2];
  C[2] := A[0] * B[1] - A[1] * B[0];
  AResult := TTopazXObject.New(VM, AArguments[0].Typ);
  ResultData := TTopazXTypeArrayData(AResult.TypData);
  ResultData.Resize(3);
  for I := 0 to 2 do
    if ElementType.CurrentKind = okLongInt then
      GPUWriteNumber(ResultData[I],
        LongInt(Int64(IntegerA[(I + 1) mod 3]) *
          IntegerB[(I + 2) mod 3] -
          Int64(IntegerA[(I + 2) mod 3]) *
          IntegerB[(I + 1) mod 3]), C[I])
    else
      GPUWriteNumber(ResultData[I], 0, C[I]);
  Result := True;
end;

function GPUMatrixMultiply(AVM: TTopazVirtualMachineBase;
  AArguments: TTopazXObjectArray; var AResult: TTopazXObject): Boolean;
var
  VM: TTopazXVirtualMachine absolute AVM;
  LeftData, RightData, ResultData: TTopazXTypeArrayData;
  ElementType: TTopazXType;
  N, Row, Column, K: SizeInt;
  IntegerSum: LongWord;
  FloatSum: Double;
  Product: Int64;
begin
  Result := False;
  if Length(AArguments) <> 2 then
    raise ETopazRuntimeError.Create(recInvalidOperation, []);
  LeftData := GPUArrayData(AArguments[0]);
  RightData := GPUArrayData(AArguments[1]);
  if (LeftData.Size <> RightData.Size) or
     not (LeftData.Size in [4, 9, 16]) then
    raise ETopazRuntimeError.Create(recInvalidOperation,
      [TopazMessage(tmMatrixMultiplyRequiresMatchingSquareMatricesOfSize)]);
  if ((GPUArrayDeclaredLength(AArguments[0]) > 0) and
      (LeftData.Size <> GPUArrayDeclaredLength(AArguments[0]))) or
     ((GPUArrayDeclaredLength(AArguments[1]) > 0) and
      (RightData.Size <> GPUArrayDeclaredLength(AArguments[1]))) then
    raise ETopazRuntimeError.Create(recInvalidOperation,
      [TopazMessage(tmMatrixDimensionsDoNotMatchTheirCore)]);
  case LeftData.Size of
    4: N := 2;
    9: N := 3;
    else
      N := 4;
  end;
  ElementType := GPUArrayElementType(AArguments[0]);
  AResult := TTopazXObject.New(VM, AArguments[0].Typ);
  ResultData := TTopazXTypeArrayData(AResult.TypData);
  ResultData.Resize(LeftData.Size);
  for Row := 0 to N - 1 do
    for Column := 0 to N - 1 do
      if ElementType.CurrentKind = okLongInt then begin
        IntegerSum := 0;
        for K := 0 to N - 1 do begin
          Product := Int64(GPUReadInteger(LeftData[Row * N + K])) *
            Int64(GPUReadInteger(RightData[K * N + Column]));
          IntegerSum := LongWord((QWord(IntegerSum) +
            QWord(Product)) and High(LongWord));
        end;
        GPUWriteNumber(ResultData[Row * N + Column],
          LongInt(IntegerSum), IntegerSum);
      end else begin
        FloatSum := 0;
        for K := 0 to N - 1 do
          FloatSum += GPUReadNumber(LeftData[Row * N + K]) *
            GPUReadNumber(RightData[K * N + Column]);
        GPUWriteNumber(ResultData[Row * N + Column], 0, FloatSum);
      end;
  Result := True;
end;

procedure RegisterStdGPU(AVM: TTopazVirtualMachineBase);
var
  VM: TTopazXVirtualMachine absolute AVM;
  Module: TTopazXModule;
  DotFunction, CrossFunction, MatrixFunction: TTopazXFunction;
  Overload: TTopazXFunctionInbuiltOverload;
  Prototype: TTopazFunctionPrototype;
  ArrayType, ElementType: TTopazXType;
  VectorSizes, MatrixSizes: array[0..2] of SizeInt;
  ScalarNames: array[0..2] of UnicodeString;
  ScalarName, ArrayName: UnicodeString;
  ScalarIndex, I: SizeInt;

  function GPUType(const AName: UnicodeString): TTopazXType;
  begin
    Result := TTopazXType(VM.GetType(Hash('CORE.GPU'),
      Hash(TopazUpperCase(AName))));
    if not Assigned(Result) then
      raise ETopazRuntimeError.Create(recInvalidOperation,
        [TopazMessage(tmMissingCoreGPUType, [AName])]);
  end;

  procedure AddOverload(var AFunction: TTopazXFunction;
    const AName: UnicodeString; AArrayType, AReturnType: TTopazXType;
    ACode: TTopazXFunctionOverloadCodePtr);
  begin
    if not Assigned(AFunction) then begin
      AFunction := TTopazXFunction.Create(AName);
      Module.AddVariable(AFunction);
    end;
    Prototype := Default(TTopazFunctionPrototype);
    Prototype.Flags := [fpfInbuilt];
    Prototype.ReturnXType := AReturnType;
    Prototype.AddParam('A', TTopazFunctionPrototypeParamProperty.Create(
      AArrayType, prfConst));
    Prototype.AddParam('B', TTopazFunctionPrototypeParamProperty.Create(
      AArrayType, prfConst));
    Prototype.UpdateHash;
    Overload := TTopazXFunctionInbuiltOverload.Create(ACode, AName);
    Overload.Prototype := Prototype;
    AFunction.Overloads.Add(Overload);
  end;

begin
  Module := VM.Modules[Hash('CORE.GPU')];
  if not Assigned(Module) then
    raise ETopazRuntimeError.Create(recInvalidOperation,
      [TopazMessage(tmCoreGPUModuleIsNotInitialized)]);
  DotFunction := nil;
  CrossFunction := nil;
  MatrixFunction := nil;
  ScalarNames[0] := 'Integer';
  ScalarNames[1] := 'Single';
  ScalarNames[2] := 'Double';
  VectorSizes[0] := 2;
  VectorSizes[1] := 3;
  VectorSizes[2] := 4;
  MatrixSizes[0] := 2;
  MatrixSizes[1] := 3;
  MatrixSizes[2] := 4;
  for ScalarIndex := Low(ScalarNames) to High(ScalarNames) do begin
    ScalarName := ScalarNames[ScalarIndex];
    ElementType := TTopazXType(VM.GetGlobalType(
      Hash(TopazUpperCase(ScalarName))));
    if not Assigned(ElementType) then
      raise ETopazRuntimeError.Create(recInvalidOperation,
        [TopazMessage(tmMissingScalarType, [ScalarName])]);
    for I := Low(VectorSizes) to High(VectorSizes) do begin
      ArrayName := ScalarName + IntToStr(VectorSizes[I]);
      ArrayType := GPUType(ArrayName);
      AddOverload(DotFunction, 'Dot', ArrayType, ElementType, @GPUArrayDot);
    end;
    ArrayName := ScalarName + '3';
    ArrayType := GPUType(ArrayName);
    AddOverload(CrossFunction, 'Cross', ArrayType, ArrayType, @GPUArrayCross);
    for I := Low(MatrixSizes) to High(MatrixSizes) do begin
      ArrayName := ScalarName + IntToStr(MatrixSizes[I]) + 'x' +
        IntToStr(MatrixSizes[I]);
      ArrayType := GPUType(ArrayName);
      AddOverload(MatrixFunction, 'MatrixMultiply', ArrayType, ArrayType,
        @GPUMatrixMultiply);
    end;
  end;
end;
