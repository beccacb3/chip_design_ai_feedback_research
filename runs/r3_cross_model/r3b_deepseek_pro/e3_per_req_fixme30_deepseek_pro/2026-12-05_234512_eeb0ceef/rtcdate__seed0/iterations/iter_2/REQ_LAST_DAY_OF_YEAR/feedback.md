### Requirement Group `[REQ_LAST_DAY_OF_YEAR]`
Requirement: The last_day_of_year flag is asserted when the current day is the last day of the month and the current month is December (12).


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: december_last_day (Dec 31 -> Jan 1 next year)
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_LAST_DAY_OF_YEAR.sv:88: FAIL: [REQ_LAST_DAY_OF_YEAR] Year mismatch: expected 2023, got 1799
       Time: 130000 Scope: tb_REQ_LAST_DAY_OF_YEAR.check_date
