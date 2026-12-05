### Requirement Group `[REQ_LAST_DAY_OF_MONTH]`
Requirement: The last_day_of_month flag is computed based on the current month and day. For months with 31 days (January, March, May, July, August, October, December), the last day is when r_day >= 31. For months with 30 days (April, June, September, November), the last day is when r_day >= 30. For February, the last day is when r_day >= 29, or when it is not a leap year and r_day == 28. For invalid month values, the flag is 0.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_LAST_DAY_OF_MONTH.sv:118: FAIL: [REQ_LAST_DAY_OF_MONTH] Test 1: Expected day=1 month=2 year=2024, got day=2 month=1 year=1800
       Time: 110000 Scope: tb_REQ_LAST_DAY_OF_MONTH.check_last_day
