### Requirement Group `[REQ_TIMER_RELOAD]`
Requirement: Reloads the timer value from the stored reload value when the timer is running,
auto-reload is enabled, and an interrupt is pending. This allows periodic interrupt
generation without manual reconfiguration.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting Test 1: reload_on_zero
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_TIMER_RELOAD.sv:127: FAIL: [REQ_TIMER_RELOAD] Test 1: After write, expected r_value=0x80000005, got 80000002
       Time: 140000 Scope: tb_REQ_TIMER_RELOAD.$unm_blk_5
