type

  TTopazARM64Emitter = class;
  TTopazNativeEmitter = TTopazARM64Emitter;

  TTopazARM64EmitterRegister = (
    regX0,  regX1,  regX2,  regX3,
    regX4,  regX5,  regX6,  regX7,
    regX8,  regX9,  regX10, regX11,
    regX12, regX13, regX14, regX15,
    regX16, regX17, regX18, regX19,
    regX20, regX21, regX22, regX23,
    regX24, regX25, regX26, regX27,
    regX28, regX29, regX30,
    regSP
  );

  { TTopazARM64Emitter }

  TTopazARM64Emitter = class(TTopazNativeBaseEmitter)
  public
    constructor Create(AVM: TTopazVirtualMachineBase);

    function Emit(AStatement: TTopazFuncDeclStatement): TTopazJITCode; override;
  end;

constructor TTopazARM64Emitter.Create(AVM: TTopazVirtualMachineBase);
begin
  inherited Create(AVM);

  //...
end;

function TTopazARM64Emitter.Emit(AStatement: TTopazFuncDeclStatement
  ): TTopazJITCode;
begin
  Result := inherited Emit(AStatement);
end;

