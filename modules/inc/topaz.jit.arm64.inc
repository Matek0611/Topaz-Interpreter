type

  TTopazARM64Emitter = class;
  TTopazNativeEmitter = TTopazARM64Emitter;

  { TTopazARM64Emitter }

  TTopazARM64Emitter = class(TTopazNativeBaseEmitter)
  public
    constructor Create(AVM: TTopazVirtualMachineBase);

    function Emit(AStatement: TTopazNativeStatement): TTopazJITCode; override;
  end;

constructor TTopazARM64Emitter.Create(AVM: TTopazVirtualMachineBase);
begin
  inherited Create(AVM);

  //...
end;

function TTopazARM64Emitter.Emit(AStatement: TTopazNativeStatement
  ): TTopazJITCode;
begin
  Result := inherited Emit(AStatement);
end;

