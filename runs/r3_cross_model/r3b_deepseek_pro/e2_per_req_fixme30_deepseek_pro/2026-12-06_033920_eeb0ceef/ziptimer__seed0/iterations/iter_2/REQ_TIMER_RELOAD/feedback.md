### Requirement Group `[REQ_TIMER_RELOAD]`
Requirement: Reloads the timer value from the stored reload value when the timer is running,
auto-reload is enabled, and an interrupt is pending. This allows periodic interrupt
generation without manual reconfiguration.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running Test 1: reload_on_zero
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ziptimer__seed0/iterations/iter_1/req_tbs/tb_REQ_TIMER_RELOAD.sv:113: FAIL: [REQ_TIMER_RELOAD] Timer value mismatch: expected 5, got 2147483653. Reason: After write, timer should be 5
       Time: 90000 Scope: tb_REQ_TIMER_RELOAD.check_timer_value
