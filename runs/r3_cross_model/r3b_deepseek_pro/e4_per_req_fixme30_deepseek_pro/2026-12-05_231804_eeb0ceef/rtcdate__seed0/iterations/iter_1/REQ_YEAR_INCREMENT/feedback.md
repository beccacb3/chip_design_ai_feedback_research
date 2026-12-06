### Requirement Group `[REQ_YEAR_INCREMENT]`
Requirement: On each i_ppd pulse, if the current day is the last day of the year (December 31), the year register increments by one. The year is represented as four BCD digits (r_year[3:0] is the ones digit, r_year[7:4] is the tens digit, r_year[11:8] is the hundreds digit, r_year[13:12] is the thousands digit). When a digit is 9, incrementing wraps it to 0 and carries to the next higher digit.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: year_ones_increment (1999 -> 2000)
Test: year_tens_increment (2009 -> 2010)
Test: year_hundreds_increment (2099 -> 2100)
Test: year_thousands_increment (2999 -> 3000)
Test: year_wrap (9999 -> 0000)
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_YEAR_INCREMENT.sv:93: FAIL: [REQ_YEAR_INCREMENT] Year mismatch. Expected 9999, got 1999
       Time: 590000 Scope: tb_REQ_YEAR_INCREMENT.check_year
