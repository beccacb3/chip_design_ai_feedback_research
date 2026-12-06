### Requirement Group `[REQ_YEAR_INCREMENT]`
Requirement: On each i_ppd pulse, if the current day is the last day of the year (December 31), the year register increments by one. The year is represented as four BCD digits (r_year[3:0] is the ones digit, r_year[7:4] is the tens digit, r_year[11:8] is the hundreds digit, r_year[13:12] is the thousands digit). When a digit is 9, incrementing wraps it to 0 and carries to the next higher digit.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_YEAR_INCREMENT.sv:73: FAIL: [REQ_YEAR_INCREMENT] year_thousands_increment initial - Expected year=0x9999, got 0x1999
       Time: 470000 Scope: tb_REQ_YEAR_INCREMENT.check_year
