### Requirement Group `[REQ_FSR_OPERATIONS]`
Requirement: The core supports indirect addressing through FSR0, FSR1, and FSR2. The FSRs can be pre-incremented, post-incremented, post-decremented, or used with an offset from the W register. The FSRs can also be loaded via the LFSR instruction or written directly through their SFR addresses.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_FSR_OPERATIONS.sv:108: FAIL: [REQ_FSR_OPERATIONS] Instruction fetch timeout
       Time: 1120000 Scope: tb_REQ_FSR_OPERATIONS.wait_fetch
