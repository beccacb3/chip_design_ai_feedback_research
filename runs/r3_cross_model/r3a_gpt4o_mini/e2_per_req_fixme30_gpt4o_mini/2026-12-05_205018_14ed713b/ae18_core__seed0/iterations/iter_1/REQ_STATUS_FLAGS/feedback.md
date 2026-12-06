### Requirement Group `[REQ_STATUS_FLAGS]`
Requirement: The core updates the status flags (N, OV, Z, DC, C) based on the result of executed operations. The flags are updated according to the instruction's status mask. The flags can also be written directly via the STATUS special function register or restored from the saved context on return from interrupt.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_FLAGS.sv:111: FAIL: [REQ_STATUS_FLAGS] Status flags mismatch. Expected: 11111, Actual: xxxxx
       Time: 10000 Scope: tb_REQ_STATUS_FLAGS.check_status_flags
