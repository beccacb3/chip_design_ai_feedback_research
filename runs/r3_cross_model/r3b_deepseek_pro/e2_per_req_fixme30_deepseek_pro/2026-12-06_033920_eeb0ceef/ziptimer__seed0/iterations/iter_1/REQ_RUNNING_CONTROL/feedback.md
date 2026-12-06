### Requirement Group `[REQ_RUNNING_CONTROL]`
Requirement: Controls the running state of the timer. The timer starts running when a write operation
writes a non-zero value to the timer data field. It stops running on reset, or when the
timer reaches zero and auto-reload is disabled.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: start_with_nonzero
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_RUNNING_CONTROL.sv:118: FAIL: [REQ_RUNNING_CONTROL] start_with_nonzero: read back value mismatch
       Time: 140000 Scope: tb_REQ_RUNNING_CONTROL.$unm_blk_4
