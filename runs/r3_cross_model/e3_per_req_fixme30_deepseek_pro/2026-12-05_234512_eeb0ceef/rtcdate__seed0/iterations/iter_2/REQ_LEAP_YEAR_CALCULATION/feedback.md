### Requirement Group `[REQ_LEAP_YEAR_CALCULATION]`
Requirement: The is_leap_year flag is computed from the year register. A year is a leap year if it is divisible by 4, and either not a century year (not divisible by 100) or a four-century year (divisible by 400). The intermediate flags year_divisible_by_four, century_year, and four_century_year are used in this calculation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_LEAP_YEAR_CALCULATION.sv:47: FAIL: [REQ_LEAP_YEAR_CALCULATION] o_wb_ack not asserted during write. data=0x07e7021c
       Time: 55000 Scope: tb_REQ_LEAP_YEAR_CALCULATION.wb_write
