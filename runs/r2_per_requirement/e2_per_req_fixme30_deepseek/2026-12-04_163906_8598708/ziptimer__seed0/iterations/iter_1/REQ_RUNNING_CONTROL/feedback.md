### Requirement Group `[REQ_RUNNING_CONTROL]`
Requirement: Controls the running state of the timer. The timer starts running when a write operation
writes a non-zero value to the timer data field. It stops running on reset, or when the
timer reaches zero and auto-reload is disabled.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_RUNNING_CONTROL tests...
  [TEST] start_with_nonzero
  [TEST] start_with_zero
  [TEST] stop_on_zero_no_reload
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_RUNNING_CONTROL.sv:190: FAIL: [REQ_RUNNING_CONTROL] Interrupt not asserted when timer reached zero
       Time: 305000 Scope: tb_REQ_RUNNING_CONTROL.test_stop_on_zero_no_reload
