### Requirement Group `[REQ_TIMER_COUNTDOWN]`
Requirement: Decrements the timer value by one each clock cycle when the timer is running, clock
enable is asserted, and no interrupt is pending. The decrement is implemented by adding
an all-ones vector, which is equivalent to subtracting one.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting countdown_active test
countdown_active test passed
Starting countdown_paused test
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ziptimer__seed0/iterations/iter_1/req_tbs/tb_REQ_TIMER_COUNTDOWN.sv:115: FAIL: [REQ_TIMER_COUNTDOWN] Timer value mismatch. Expected 10, got 9
       Time: 320000 Scope: tb_REQ_TIMER_COUNTDOWN.check_timer_value
