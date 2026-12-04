### Requirement Group `[REQ_RUNNING_CONTROL]`
Requirement: Controls the running state of the timer. The timer starts running when a write operation
writes a non-zero value to the timer data field. It stops running on reset, or when the
timer reaches zero and auto-reload is disabled.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_RUNNING_CONTROL tests...
  [TEST] start_with_nonzero
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_RUNNING_CONTROL.sv:120: FAIL: [REQ_RUNNING_CONTROL] Timer did not start counting down after non-zero write. Expected 3, got 0
       Time: 96000 Scope: tb_REQ_RUNNING_CONTROL.test_start_with_nonzero
