### Requirement Group `[REQ_TIMER_VALUE_LOAD]`
Requirement: Loads the timer value from the Wishbone write data. On any write operation, the timer
value is set to the lower bits of the written data, regardless of the auto-reload flag.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_TIMER_VALUE_LOAD.sv:90: FAIL: [REQ_TIMER_VALUE_LOAD] load_with_auto_reload - Expected 0xff, got 0x800000ff
       Time: 145000 Scope: tb_REQ_TIMER_VALUE_LOAD.check_timer_value
