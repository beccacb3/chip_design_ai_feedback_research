### Requirement Group `[REQ_FSR_OPERATIONS]`
Requirement: The core supports indirect addressing through FSR0, FSR1, and FSR2. The FSRs can be pre-incremented, post-incremented, post-decremented, or used with an offset from the W register. The FSRs can also be loaded via the LFSR instruction or written directly through their SFR addresses.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_FSR_OPERATIONS.sv:195: FAIL: [REQ_FSR_OPERATIONS] FSR          0 value mismatch. Expected: 01, Actual: xx
       Time: 20000 Scope: tb_REQ_FSR_OPERATIONS.check_fsr
