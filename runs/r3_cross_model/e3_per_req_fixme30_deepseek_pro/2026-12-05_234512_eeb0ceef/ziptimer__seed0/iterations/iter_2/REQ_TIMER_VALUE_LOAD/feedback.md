### Requirement Group `[REQ_TIMER_VALUE_LOAD]`
Requirement: Loads the timer value from the Wishbone write data. On any write operation, the timer
value is set to the lower bits of the written data, regardless of the auto-reload flag.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ziptimer__seed0/iterations/iter_1/req_tbs/tb_REQ_TIMER_VALUE_LOAD.sv:95: FAIL: [REQ_TIMER_VALUE_LOAD] Timer value mismatch. Expected: 3735928556, Got: 3735928554
       Time: 140000 Scope: tb_REQ_TIMER_VALUE_LOAD.check_timer_value
