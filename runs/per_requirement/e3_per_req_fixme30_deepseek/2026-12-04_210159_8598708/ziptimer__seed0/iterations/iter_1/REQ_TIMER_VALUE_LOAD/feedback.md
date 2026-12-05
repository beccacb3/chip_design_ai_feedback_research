### Requirement Group `[REQ_TIMER_VALUE_LOAD]`
Requirement: Loads the timer value from the Wishbone write data. On any write operation, the timer
value is set to the lower bits of the written data, regardless of the auto-reload flag.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing load_timer_value scenario...
Testing load_zero_value scenario...
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_TIMER_VALUE_LOAD.sv:153: FAIL: [REQ_TIMER_VALUE_LOAD] load_zero_value - Interrupt should be asserted when timer value is zero
       Time: 285000 Scope: tb_REQ_TIMER_VALUE_LOAD.test_load_zero_value
