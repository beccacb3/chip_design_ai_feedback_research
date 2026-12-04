### Requirement Group `[REQ_MONTH_INCREMENT]`
Requirement: On each i_ppd pulse, if the current day is the last day of the month, the month register increments by one. If the current day is the last day of the year (December 31), the month resets to 1 (January). The month is represented as two BCD digits (r_mon[3:0] is the ones digit, r_mon[4] is the tens digit). When the ones digit is 9, incrementing wraps it to 0 and increments the tens digit.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_MONTH_INCREMENT.sv:105: FAIL: [REQ_MONTH_INCREMENT] month_increment setup: Expected year=2020 mon=1 day=31, got year=1796 mon=1 day=11
       Time: 50000 Scope: tb_REQ_MONTH_INCREMENT.check_date
