### Requirement Group `[REQ_MONTH_INCREMENT]`
Requirement: On each i_ppd pulse, if the current day is the last day of the month, the month register increments by one. If the current day is the last day of the year (December 31), the month resets to 1 (January). The month is represented as two BCD digits (r_mon[3:0] is the ones digit, r_mon[4] is the tens digit). When the ones digit is 9, incrementing wraps it to 0 and increments the tens digit.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_MONTH_INCREMENT.sv:100: FAIL: [REQ_MONTH_INCREMENT] initial_setup: Expected day=31 mon=1 year=2020, got day=1 mon=7 year=0
       Time: 50000 Scope: tb_REQ_MONTH_INCREMENT.check_date
