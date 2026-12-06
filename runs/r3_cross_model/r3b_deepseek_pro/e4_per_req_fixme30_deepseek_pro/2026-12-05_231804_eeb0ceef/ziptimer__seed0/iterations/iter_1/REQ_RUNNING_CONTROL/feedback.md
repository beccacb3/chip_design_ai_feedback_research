### Requirement Group `[REQ_RUNNING_CONTROL]`
Requirement: Controls the running state of the timer. The timer starts running when a write operation
writes a non-zero value to the timer data field. It stops running on reset, or when the
timer reaches zero and auto-reload is disabled.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: start_with_nonzero
  start_with_nonzero PASSED
Test: start_with_zero
  start_with_zero PASSED
Test: stop_on_zero_no_reload
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_RUNNING_CONTROL.sv:113: FAIL: [REQ_RUNNING_CONTROL] Interrupt not asserted when expected
       Time: 420000 Scope: tb_REQ_RUNNING_CONTROL.check_int_asserted
