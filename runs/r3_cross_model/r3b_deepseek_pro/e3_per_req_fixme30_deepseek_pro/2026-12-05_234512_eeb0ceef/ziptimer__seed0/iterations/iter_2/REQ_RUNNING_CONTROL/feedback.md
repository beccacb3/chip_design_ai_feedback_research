### Requirement Group `[REQ_RUNNING_CONTROL]`
Requirement: Controls the running state of the timer. The timer starts running when a write operation
writes a non-zero value to the timer data field. It stops running on reset, or when the
timer reaches zero and auto-reload is disabled.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running: start_with_nonzero
Running: start_with_zero
Running: stop_on_zero_no_reload
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ziptimer__seed0/iterations/iter_1/req_tbs/tb_REQ_RUNNING_CONTROL.sv:163: FAIL: [REQ_RUNNING_CONTROL] stop_on_zero_no_reload: o_int not asserted when timer reached zero.
       Time: 340000 Scope: tb_REQ_RUNNING_CONTROL
