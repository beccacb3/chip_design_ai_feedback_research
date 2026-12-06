### Requirement Group `[REQ_STATUS_FLAGS]`
Requirement: The core updates the status flags (N, OV, Z, DC, C) based on the result of executed operations. The flags are updated according to the instruction's status mask. The flags can also be written directly via the STATUS special function register or restored from the saved context on return from interrupt.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: status_all
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_STATUS_FLAGS.sv:124: FAIL: [REQ_STATUS_FLAGS] status_all: Expected STATUS=0x0b, got 0x00
       Time: 255000 Scope: tb_REQ_STATUS_FLAGS.check_status
