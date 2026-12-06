### Requirement Group `[REQ_SPECIAL_FUNCTION_REGISTERS]`
Requirement: The core provides access to special function registers (SFRs) through the data memory address space. SFRs include STATUS, WREG, BSR, FSRs, PROD, PRNG, TABLAT, TBLPTR, PCL, PCLATH, PCLATU, STKPTR, TOS, and WDTCON. Reads from SFRs return the current register values, and writes update the corresponding registers.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_SPECIAL_FUNCTION_REGISTERS.sv:417: FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_wdtcon failed
       Time: 395000 Scope: tb_REQ_SPECIAL_FUNCTION_REGISTERS.test_read_wdtcon
