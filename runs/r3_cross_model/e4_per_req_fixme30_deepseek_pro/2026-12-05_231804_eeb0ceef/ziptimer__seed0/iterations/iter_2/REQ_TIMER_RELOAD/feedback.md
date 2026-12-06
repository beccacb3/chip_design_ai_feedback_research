### Requirement Group `[REQ_TIMER_RELOAD]`
Requirement: Reloads the timer value from the stored reload value when the timer is running,
auto-reload is enabled, and an interrupt is pending. This allows periodic interrupt
generation without manual reconfiguration.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running Test 1: reload_on_zero
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ziptimer__seed0/iterations/iter_1/req_tbs/tb_REQ_TIMER_RELOAD.sv:226: FAIL: [REQ_TIMER_RELOAD] After 3 cycles, expected 0x80000002, got 0x80000000
       Time: 330000 Scope: tb_REQ_TIMER_RELOAD
