### Requirement Group `[REQ_SPECIAL_FUNCTION_REGISTERS]`
Requirement: The core provides access to special function registers (SFRs) through the data memory address space. SFRs include STATUS, WREG, BSR, FSRs, PROD, PRNG, TABLAT, TBLPTR, PCL, PCLATH, PCLATU, STKPTR, TOS, and WDTCON. Reads from SFRs return the current register values, and writes update the corresponding registers.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_SPECIAL_FUNCTION_REGISTERS.sv:151: FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] WDTCON read mismatch: expected 5a, got xx
       Time: 90000 Scope: tb_REQ_SPECIAL_FUNCTION_REGISTERS.check_sfr_read
