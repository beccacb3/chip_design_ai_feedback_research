### Requirement Group `[REQ_LAST_DAY_OF_YEAR]`
Requirement: The last_day_of_year flag is asserted when the current day is the last day of the month and the current month is December (12).


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing december_last_day scenario...
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_LAST_DAY_OF_YEAR.sv:104: FAIL: [REQ_LAST_DAY_OF_YEAR] December 31 should roll to day 1, got 2
       Time: 80000 Scope: tb_REQ_LAST_DAY_OF_YEAR.check_december_last_day
