### Requirement Group `[REQ_MONTH_VALIDATION]`
Requirement: The month register is validated on every clock cycle. If the month value is 0, greater than 12, or has a BCD ones digit greater than 9, the month is reset to 1.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test_month_zero...
test_month_zero PASSED
Running test_month_overflow...
test_month_overflow PASSED
Running test_month_bcd_invalid...
test_month_bcd_invalid PASSED
Running test_month_continuous_validation...
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_MONTH_VALIDATION.sv:68: FAIL: [REQ_MONTH_VALIDATION] Month mismatch. Expected: 12, Got: 1
       Time: 1140000 Scope: tb_REQ_MONTH_VALIDATION.check_month
