### Requirement Group `[REQ_FSR_OPERATIONS]`
Requirement: The core supports indirect addressing through FSR0, FSR1, and FSR2. The FSRs can be pre-incremented, post-incremented, post-decremented, or used with an offset from the W register. The FSRs can also be loaded via the LFSR instruction or written directly through their SFR addresses.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_FSR_OPERATIONS tests...
Test 1: FSR0 post-increment
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_FSR_OPERATIONS.sv:276: FAIL: [REQ_FSR_OPERATIONS] FSR0 postinc write to initial addr failed. Expected AB at 100, got 00
       Time: 695000 Scope: tb_REQ_FSR_OPERATIONS.test_postinc
