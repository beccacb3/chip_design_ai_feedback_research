### Requirement Group `[REQ_TIMER_COUNTDOWN]`
Requirement: Decrements the timer value by one each clock cycle when the timer is running, clock
enable is asserted, and no interrupt is pending. The decrement is implemented by adding
an all-ones vector, which is equivalent to subtracting one.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
--- Test: countdown_active ---
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ziptimer__seed0/iterations/iter_1/req_tbs/tb_REQ_TIMER_COUNTDOWN.sv:123: FAIL: [REQ_TIMER_COUNTDOWN] countdown_active after 5 cycles: value mismatch. Expected 5, got 2
       Time: 140000 Scope: tb_REQ_TIMER_COUNTDOWN.check_state
