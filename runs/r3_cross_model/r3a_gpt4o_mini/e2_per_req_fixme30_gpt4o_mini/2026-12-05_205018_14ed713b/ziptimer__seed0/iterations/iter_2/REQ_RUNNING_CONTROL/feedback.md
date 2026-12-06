### Requirement Group `[REQ_RUNNING_CONTROL]`
Requirement: Controls the running state of the timer. The timer starts running when a write operation
writes a non-zero value to the timer data field. It stops running on reset, or when the
timer reaches zero and auto-reload is disabled.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ziptimer__seed0/iterations/iter_1/req_tbs/tb_REQ_RUNNING_CONTROL.sv:141: FAIL: [REQ_RUNNING_CONTROL] Timer did not stop after reaching zero with no reload.
       Time: 225000 Scope: tb_REQ_RUNNING_CONTROL.stop_on_zero_no_reload
