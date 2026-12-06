### Requirement Group `[REQ_RUNNING_CONTROL]`
Requirement: Controls the running state of the timer. The timer starts running when a write operation
writes a non-zero value to the timer data field. It stops running on reset, or when the
timer reaches zero and auto-reload is disabled.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: start_with_nonzero
  start_with_nonzero passed
Test: start_with_zero
  start_with_zero passed
Test: stop_on_zero_no_reload
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ziptimer__seed0/iterations/iter_1/req_tbs/tb_REQ_RUNNING_CONTROL.sv:202: FAIL: [REQ_RUNNING_CONTROL] stop_on_zero_no_reload: o_int not asserted when timer reached zero
       Time: 550000 Scope: tb_REQ_RUNNING_CONTROL.$unm_blk_13
