### Requirement Group `[REQ_TIMER_RELOAD]`
Requirement: Reloads the timer value from the stored reload value when the timer is running,
auto-reload is enabled, and an interrupt is pending. This allows periodic interrupt
generation without manual reconfiguration.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing reload_on_zero scenario...
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_TIMER_RELOAD.sv:163: FAIL: [REQ_TIMER_RELOAD] Interrupt should be asserted for second test
       Time: 286000 Scope: tb_REQ_TIMER_RELOAD.test_reload_on_zero
