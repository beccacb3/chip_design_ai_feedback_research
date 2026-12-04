### Requirement Group `[REQ_DAY_VALIDATION]`
Requirement: The day register is validated on every clock cycle. If the day value is 0, greater than 31, or has a BCD ones digit greater than 9, the day is reset to 1.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_DAY_VALIDATION.sv:91: FAIL: [REQ_DAY_VALIDATION] day_overflow: Expected day 1, got 32
       Time: 120000 Scope: tb_REQ_DAY_VALIDATION.check_day_after_write
