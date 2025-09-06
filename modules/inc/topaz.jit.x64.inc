type

  TTopazX64Emitter = class;
  TTopazNativeEmitter = TTopazX64Emitter;

  { TTopazX64Emitter }

  TTopazX64Emitter = class(TTopazNativeBaseEmitter)
  public
    constructor Create(AVM: TTopazVirtualMachineBase);

    function Emit(AStatement: TTopazNativeStatement): TTopazJITCode; override;
  end;

constructor TTopazX64Emitter.Create(AVM: TTopazVirtualMachineBase);
begin
  inherited Create(AVM);


end;

function TTopazX64Emitter.Emit(AStatement: TTopazNativeStatement
  ): TTopazJITCode;
begin
  Result := inherited Emit(AStatement);
end;
