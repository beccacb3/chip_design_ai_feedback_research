### Requirement Group `[REQ_TIMER_COUNTDOWN]`
Requirement: Decrements the timer value by one each clock cycle when the timer is running, clock
enable is asserted, and no interrupt is pending. The decrement is implemented by adding
an all-ones vector, which is equivalent to subtracting one.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_TIMER_COUNTDOWN.sv:113: FAIL: [REQ_TIMER_COUNTDOWN] Acknowledgment not received after starting timer.
       Time: 40000 Scope: tb_REQ_TIMER_COUNTDOWN.start_timer
