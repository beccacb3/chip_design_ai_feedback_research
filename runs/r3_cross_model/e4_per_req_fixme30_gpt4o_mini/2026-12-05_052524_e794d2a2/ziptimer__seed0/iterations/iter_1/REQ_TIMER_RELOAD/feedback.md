### Requirement Group `[REQ_TIMER_RELOAD]`
Requirement: Reloads the timer value from the stored reload value when the timer is running,
auto-reload is enabled, and an interrupt is pending. This allows periodic interrupt
generation without manual reconfiguration.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_TIMER_RELOAD.sv:71: FAIL: [REQ_TIMER_RELOAD] Expected timer value to reload to 3.
       Time: 75000 Scope: tb_REQ_TIMER_RELOAD
