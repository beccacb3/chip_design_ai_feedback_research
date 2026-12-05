### Requirement Group `[REQ_LEAP_YEAR_CALCULATION]`
Requirement: The is_leap_year flag is computed from the year register. A year is a leap year if it is divisible by 4, and either not a century year (not divisible by 100) or a four-century year (divisible by 400). The intermediate flags year_divisible_by_four, century_year, and four_century_year are used in this calculation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_LEAP_YEAR_CALCULATION.sv:86: FAIL: [REQ_LEAP_YEAR_CALCULATION] Regular leap year 2024: Year write/read mismatch. Expected 2024, got 16
       Time: 50000 Scope: tb_REQ_LEAP_YEAR_CALCULATION.test_leap_year
