### Requirement Group `[REQ_MONTH_VALIDATION]`
Requirement: The month register is validated on every clock cycle. If the month value is 0, greater than 12, or has a BCD ones digit greater than 9, the month is reset to 1.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_MONTH_VALIDATION.sv:70: FAIL: [REQ_MONTH_VALIDATION] month_bcd_valid_10: Expected month 10, got 1
       Time: 170000 Scope: tb_REQ_MONTH_VALIDATION.check_month_after_write
