### Requirement Group `[REQ_DAY_INCREMENT]`
Requirement: On each i_ppd pulse, the day register increments by one. If the current day is the last day of the month, the day resets to 1. The day is represented as two BCD digits (r_day[3:0] is the ones digit, r_day[5:4] is the tens digit). When the ones digit is 9, incrementing wraps it to 0 and increments the tens digit.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_DAY_INCREMENT.sv:145: FAIL: [REQ_DAY_INCREMENT] Expected day 30, got 1
       Time: 90000 Scope: tb_REQ_DAY_INCREMENT.check_day
