### Requirement Group `[REQ_TIMER_VALUE_LOAD]`
Requirement: Loads the timer value from the Wishbone write data. On any write operation, the timer
value is set to the lower bits of the written data, regardless of the auto-reload flag.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: load_timer_value - Loading 0x12345678
Test: load_timer_value - Loading 0xDEADBEEF
Test: load_timer_value - Loading 0x80000001
Test: load_zero_value - Loading 0x00000000
Test: load_timer_value - Loading 0xFFFFFFFF
Test: load_zero_value - Loading 0x00000000 again
Test: load_timer_value - Loading 0x80000000 (auto_reload set)
Test: load_timer_value - Loading 0x7FFFFFFF (auto_reload clear)
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_TIMER_VALUE_LOAD.sv:180: FAIL: [REQ_TIMER_VALUE_LOAD] load_timer_value - Timer value not loaded while running
       Time: 685000 Scope: tb_REQ_TIMER_VALUE_LOAD
