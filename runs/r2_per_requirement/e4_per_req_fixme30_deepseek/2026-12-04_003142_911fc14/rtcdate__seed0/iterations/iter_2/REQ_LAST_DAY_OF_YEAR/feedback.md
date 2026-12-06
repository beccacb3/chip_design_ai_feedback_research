### Requirement Group `[REQ_LAST_DAY_OF_YEAR]`
Requirement: The last_day_of_year flag is asserted when the current day is the last day of the month and the current month is December (12).


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_LAST_DAY_OF_YEAR.sv:115: FAIL: [REQ_LAST_DAY_OF_YEAR] December 31 should increment to Jan 1 next year. Got day=2 mon=1 year=1799
       Time: 110000 Scope: tb_REQ_LAST_DAY_OF_YEAR.check_last_day_of_year
