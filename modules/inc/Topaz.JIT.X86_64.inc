{ Topaz x86-64 Assembler }

type
  trType = (
    trNONE,
    trAL, trCL, trDL, trBL, trAH, trCH, trDH, trBH,
    trSPL, trBPL, trSIL, trDIL, trR8B, trR9B, trR10B, trR11B,
    trR12B, trR13B, trR14B, trR15B,
    trAX, trCX, trDX, trBX, trSP, trBP, trSI, trDI,
    trR8W, trR9W, trR10W, trR11W, trR12W, trR13W, trR14W, trR15W,
    trEAX, trECX, trEDX, trEBX, trESP, trEBP, trESI, trEDI,
    trR8D, trR9D, trR10D, trR11D, trR12D, trR13D, trR14D, trR15D,
    trRAX, trRCX, trRDX, trRBX, trRSP, trRBP, trRSI, trRDI,
    trR8, trR9, trR10, trR11, trR12, trR13, trR14, trR15,
    trES, trCS, trSS, trDS, trFS, trGS,
    trCR0, trCR1, trCR2, trCR3, trCR4, trCR5, trCR6, trCR7,
    trCR8, trCR9, trCR10, trCR11, trCR12, trCR13, trCR14, trCR15,
    trDR0, trDR1, trDR2, trDR3, trDR4, trDR5, trDR6, trDR7,
    trDR8, trDR9, trDR10, trDR11, trDR12, trDR13, trDR14, trDR15,
    trMM0, trMM1, trMM2, trMM3, trMM4, trMM5, trMM6, trMM7,
    trST0, trST1, trST2, trST3, trST4, trST5, trST6, trST7,
    trXMM0, trXMM1, trXMM2, trXMM3, trXMM4, trXMM5, trXMM6, trXMM7,
    trXMM8, trXMM9, trXMM10, trXMM11, trXMM12, trXMM13, trXMM14, trXMM15,
    trYMM0, trYMM1, trYMM2, trYMM3, trYMM4, trYMM5, trYMM6, trYMM7,
    trYMM8, trYMM9, trYMM10, trYMM11, trYMM12, trYMM13, trYMM14, trYMM15,
    trRIP,
    trOP_REG, trOP_MEM, trOP_PTR, trOP_IMM, trOP_JIMM, trOP_CONST
  );

const
  TOPAZ_X86_REGISTERS: array[0..138] of String = (
    'al', 'cl', 'dl', 'bl',
    'ah', 'ch', 'dh', 'bh',
    'spl', 'bpl', 'sil', 'dil',
    'r8b', 'r9b', 'r10b', 'r11b',
    'r12b', 'r13b', 'r14b', 'r15b',
    'ax', 'cx', 'dx', 'bx',
    'sp', 'bp', 'si', 'di',
    'r8w', 'r9w', 'r10w', 'r11w',
    'r12w', 'r13w', 'r14w', 'r15w',
    'eax', 'ecx', 'edx', 'ebx',
    'esp', 'ebp', 'esi', 'edi',
    'r8d', 'r9d', 'r10d', 'r11d',
    'r12d', 'r13d', 'r14d', 'r15d',
    'rax', 'rcx', 'rdx', 'rbx',
    'rsp', 'rbp', 'rsi', 'rdi',
    'r8', 'r9', 'r10', 'r11',
    'r12', 'r13', 'r14', 'r15',
    'es', 'cs', 'ss', 'ds',
    'fs', 'gs',
    'cr0', 'cr1', 'cr2', 'cr3',
    'cr4', 'cr5', 'cr6', 'cr7',
    'cr8', 'cr9', 'cr10', 'cr11',
    'cr12', 'cr13', 'cr14', 'cr15',
    'dr0', 'dr1', 'dr2', 'dr3',
    'dr4', 'dr5', 'dr6', 'dr7',
    'dr8', 'dr9', 'dr10', 'dr11',
    'dr12', 'dr13', 'dr14', 'dr15',
    'mm0', 'mm1', 'mm2', 'mm3',
    'mm4', 'mm5', 'mm6', 'mm7',
    'st0', 'st1', 'st2', 'st3',
    'st4', 'st5', 'st6', 'st7',
    'xmm0', 'xmm1', 'xmm2', 'xmm3',
    'xmm4', 'xmm5', 'xmm6', 'xmm7',
    'xmm8', 'xmm9', 'xmm10', 'xmm11',
    'xmm12', 'xmm13', 'xmm14', 'xmm15',
    'ymm0', 'ymm1', 'ymm2', 'ymm3',
    'ymm4', 'ymm5', 'ymm6', 'ymm7',
    'ymm8', 'ymm9', 'ymm10', 'ymm11',
    'ymm12', 'ymm13', 'ymm14', 'ymm15',
    'rip'
  );

function DisassembleX86_64(ACode: TTopazJITCode; AMode: TTopazNativeAssemblerMode; AFlags: TTopazNativeAssemblerFlags): TTopazSourceString;
begin
  Result := '';


end;
