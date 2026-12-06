### Requirement Group `[REQ_DAY_VALIDATION]`
Requirement: The day register is validated on every clock cycle. If the day value is 0, greater than 31, or has a BCD ones digit greater than 9, the day is reset to 1.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test: day_zero
Running test: day_overflow
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_DAY_VALIDATION.sv:70: FAIL: [REQ_DAY_VALIDATION] day_overflow: day=0x99 should be corrected to 0x01 - Expected day=0x1, got 0x19
       Time: 330000 Scope: tb_REQ_DAY_VALIDATION.check_day
