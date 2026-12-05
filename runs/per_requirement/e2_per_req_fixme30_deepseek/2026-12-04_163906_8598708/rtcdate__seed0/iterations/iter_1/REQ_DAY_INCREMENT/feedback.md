### Requirement Group `[REQ_DAY_INCREMENT]`
Requirement: On each i_ppd pulse, the day register increments by one. If the current day is the last day of the month, the day resets to 1. The day is represented as two BCD digits (r_day[3:0] is the ones digit, r_day[5:4] is the tens digit). When the ones digit is 9, incrementing wraps it to 0 and increments the tens digit.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_DAY_INCREMENT.sv:90: FAIL: [REQ_DAY_INCREMENT] normal_day_increment: Day mismatch. Expected 22, got 23
       Time: 135000 Scope: tb_REQ_DAY_INCREMENT.check_date
