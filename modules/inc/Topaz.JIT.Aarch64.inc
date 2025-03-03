{ Topaz Aarch64 Assembler }

type

  TAarchOp64Type = (
    op64NONE, op64REGGP, op64REGGPINC, op64REGGPEXT, op64REGSP, op64REGFP,
    op64REGVEC, op64REGVTBL, op64REGVIDX, op64REGVTBLIDX, op64MEMUOFF,
    op64MEMSOFF, op64MEMSOFFPRE, op64MEMSOFFPOST, op64MEMREG, op64MEMREGPOST,
    op64MEMINC, op64COND, op64PRFOP, op64SYSREG, op64IMMSMALL, op64SIMM,
    op64UIMM, op64UIMMSHIFT, op64IMMLARGE, op64RELADDR, op64IMMFLOAT
  );

  TAarchOp64Prf = (
    prfPLDL1KEEP, prfPLDL1STRM, prfPLDL2KEEP, prfPLDL2STRM, prfPLDL3KEEP,
    prfPLDL3STRM, prfPLIL1KEEP, prfPLIL1STRM, prfPLIL2KEEP, prfPLIL2STRM,
    prfPLIL3KEEP, prfPLIL3STRM, prfPSTL1KEEP, prfPSTL1STRM, prfPSTL2KEEP,
    prfPSTL2STRM, prfPSTL3KEEP, prfPSTL3STRM
  );

  TAarchOp64Cond = (
    condEQ = $0, condNE = $1, condCS = $2, condHS = $2, condCC = $3,
    condLO = $3, condMI = $4, condPL = $5, condVS = $6, condVC = $7,
    condHI = $8, condLS = $9, condGE = $A, condLT = $B, condGT = $C,
    condLE = $D, condAL = $E, condNV = $F
  );

  TAarchOp64 = packed record
    Typ: TAarchOp64Type;
    case Boolean of
      False: (
        case Byte of
          0: (Reg: Byte);
          1: (PrfOp: TAarchOp64Prf);
          2: (
            ImmShift: packed record
              Mask: Boolean;
              Shift: 0..127;
            end
          );
      );
      True: (
        case Byte of
          0: (
            RegGP: packed record
              SF: Boolean;
            end;
          );
          1: (
            RegGPEXT: packed record
              SF: Boolean;
              Ext: 0..127;
              Shift: Byte;
            end;
          );
          2: (
            RegFP: packed record
              Size: Byte;
            end;
          );
          3: (
            RegVEC: packed record
              VA: Byte;
            end;
          );
          4: (
            RegVIDX: packed record
              ESize: Byte;
              Elem: Byte;
            end;
          );
          5: (
            RegVTBL: packed record
              VA: Byte;
              Cnt: Byte;
            end;
          );
          6: (
            RegVTBLIDX: packed record
              ESize: 0..15;
              Elem: 0..15;
              Cnt: Byte;
            end;
          );
          7: (
            MemReg: packed record
              SC: Boolean;
              Ext: 0..15;
              Shift: 0..7;
              OffReg: Byte;
            end;
          );
          8: (SysReg: Word);
          9: (UImm16: Word);
          10: (SImm16: ShortInt);
          11: (Cond: TAarchOp64Cond);
      );
  end;

  TAarchInst64 = packed record

  end;


function DisassembleAarch64(ACode: TTopazJITCode; AMode: TTopazNativeAssemblerMode; AFlags: TTopazNativeAssemblerFlags): TTopazSourceString;
begin
  Result := '';


end;
