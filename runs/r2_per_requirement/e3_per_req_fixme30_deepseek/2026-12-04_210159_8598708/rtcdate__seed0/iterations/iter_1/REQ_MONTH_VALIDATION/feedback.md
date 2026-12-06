### Requirement Group `[REQ_MONTH_VALIDATION]`
Requirement: The month register is validated on every clock cycle. If the month value is 0, greater than 12, or has a BCD ones digit greater than 9, the month is reset to 1.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: month_zero
Test 2: month_overflow (13)
Test 3: month_overflow (255)
Test 4: month_bcd_invalid (0x0A)
Test 5: month_bcd_invalid (0x1F)
Test 6: valid month 5
Test 7: valid month 12
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_MONTH_VALIDATION.sv:80: FAIL: [REQ_MONTH_VALIDATION] valid_month_12: Expected month 0xc, got 0x1
       Time: 290000 Scope: tb_REQ_MONTH_VALIDATION.check_month_after_write
