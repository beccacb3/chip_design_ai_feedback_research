### Requirement Group `[REQ_TIMER_RELOAD]`
Requirement: Reloads the timer value from the stored reload value when the timer is running,
auto-reload is enabled, and an interrupt is pending. This allows periodic interrupt
generation without manual reconfiguration.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting test: reload_on_zero
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ziptimer__seed0/iterations/iter_1/req_tbs/tb_REQ_TIMER_RELOAD.sv:118: FAIL: [REQ_TIMER_RELOAD] Initial timer value after write - Expected timer value 5, got 2147483653
       Time: 85000 Scope: tb_REQ_TIMER_RELOAD.check_timer_value
