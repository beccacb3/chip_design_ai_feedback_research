### Requirement Group `[REQ_DAY_VALIDATION]`
Requirement: The day register is validated on every clock cycle. If the day value is 0, greater than 31, or has a BCD ones digit greater than 9, the day is reset to 1.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test_day_zero...
test_day_zero PASSED
Running test_day_overflow...
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_DAY_VALIDATION.sv:66: FAIL: [REQ_DAY_VALIDATION] Day mismatch: expected 0x01, got 0x19
       Time: 390000 Scope: tb_REQ_DAY_VALIDATION.check_day
