### Requirement Group `[REQ_LEAP_YEAR_CALCULATION]`
Requirement: The is_leap_year flag is computed from the year register. A year is a leap year if it is divisible by 4, and either not a century year (not divisible by 100) or a four-century year (divisible by 400). The intermediate flags year_divisible_by_four, century_year, and four_century_year are used in this calculation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_LEAP_YEAR_CALCULATION.sv:94: FAIL: [REQ_LEAP_YEAR_CALCULATION] Date write/read mismatch: expected 2000-1-1, got 1792-1-1
       Time: 180000 Scope: tb_REQ_LEAP_YEAR_CALCULATION.verify_date
