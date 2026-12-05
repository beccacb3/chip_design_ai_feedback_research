### Requirement Group `[REQ_RUNNING_CONTROL]`
Requirement: Controls the running state of the timer. The timer starts running when a write operation
writes a non-zero value to the timer data field. It stops running on reset, or when the
timer reaches zero and auto-reload is disabled.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_RUNNING_CONTROL tests...
  Test: start_with_nonzero
  Test: start_with_zero
  Test: stop_on_zero_no_reload
  Test: reset_asserted
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ziptimer__seed0/iterations/iter_1/req_tbs/tb_REQ_RUNNING_CONTROL.sv:227: FAIL: [REQ_RUNNING_CONTROL] reset_asserted: Timer value should be 0 after reset, got 4
       Time: 460000 Scope: tb_REQ_RUNNING_CONTROL.test_reset_asserted
