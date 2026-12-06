### Requirement Group `[REQ_TIMER_COUNTDOWN]`
Requirement: Decrements the timer value by one each clock cycle when the timer is running, clock
enable is asserted, and no interrupt is pending. The decrement is implemented by adding
an all-ones vector, which is equivalent to subtracting one.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_TIMER_COUNTDOWN.sv:126: FAIL: [REQ_TIMER_COUNTDOWN] Timer configuration not acknowledged.
       Time: 40000 Scope: tb_REQ_TIMER_COUNTDOWN.start_timer
