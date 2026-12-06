### Requirement Group `[REQ_SPECIAL_FUNCTION_REGISTERS]`
Requirement: The core provides access to special function registers (SFRs) through the data memory address space. SFRs include STATUS, WREG, BSR, FSRs, PROD, PRNG, TABLAT, TBLPTR, PCL, PCLATH, PCLATU, STKPTR, TOS, and WDTCON. Reads from SFRs return the current register values, and writes update the corresponding registers.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_SPECIAL_FUNCTION_REGISTERS.sv:195: FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] Expected instruction fetch strobe
       Time: 36000 Scope: tb_REQ_SPECIAL_FUNCTION_REGISTERS.fetch_instruction
