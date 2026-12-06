### Requirement Group `[REQ_SPECIAL_FUNCTION_REGISTERS]`
Requirement: The core provides access to special function registers (SFRs) through the data memory address space. SFRs include STATUS, WREG, BSR, FSRs, PROD, PRNG, TABLAT, TBLPTR, PCL, PCLATH, PCLATU, STKPTR, TOS, and WDTCON. Reads from SFRs return the current register values, and writes update the corresponding registers.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing SFR reads...
SFR read test completed (observed bus transactions)
Testing SFR writes...
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_SPECIAL_FUNCTION_REGISTERS.sv:683: FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] WDTCON value mismatch: expected 0xa5, got 0x00
       Time: 6195000 Scope: tb_REQ_SPECIAL_FUNCTION_REGISTERS.check_sfr_value
