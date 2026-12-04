### Requirement Group `[REQ_TIMER_COUNTDOWN]`
Requirement: Decrements the timer value by one each clock cycle when the timer is running, clock
enable is asserted, and no interrupt is pending. The decrement is implemented by adding
an all-ones vector, which is equivalent to subtracting one.


### compile feedback
Compilation failed:
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_TIMER_COUNTDOWN.sv:100: syntax error
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_TIMER_COUNTDOWN.sv:100: error: Port ``expected'' has already been declared a port.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_TIMER_COUNTDOWN.sv:105: error: Syntax error in task/function port declaration.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_TIMER_COUNTDOWN.sv:106: syntax error
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_TIMER_COUNTDOWN.sv:111: error: malformed statement
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_TIMER_COUNTDOWN.sv:115: syntax error
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_TIMER_COUNTDOWN.sv:115: error: malformed statement
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_TIMER_COUNTDOWN.sv:121: warning: task definition for "test_countdown_active" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_TIMER_COUNTDOWN.sv:172: warning: task definition for "test_countdown_paused" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_TIMER_COUNTDOWN.sv:224: warning: task definition for "test_countdown_suspended_on_int" has an empty port declaration list!
