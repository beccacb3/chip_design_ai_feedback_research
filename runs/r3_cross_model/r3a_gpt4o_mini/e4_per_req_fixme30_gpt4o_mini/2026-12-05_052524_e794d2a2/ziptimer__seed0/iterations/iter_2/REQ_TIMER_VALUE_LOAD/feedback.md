### Requirement Group `[REQ_TIMER_VALUE_LOAD]`
Requirement: Loads the timer value from the Wishbone write data. On any write operation, the timer
value is set to the lower bits of the written data, regardless of the auto-reload flag.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ziptimer__seed0/iterations/iter_1/req_tbs/tb_REQ_TIMER_VALUE_LOAD.sv:79: FAIL: [REQ_TIMER_VALUE_LOAD] Acknowledgment not received after loading timer value.
       Time: 40000 Scope: tb_REQ_TIMER_VALUE_LOAD.load_timer_value
