### Requirement Group `[REQ_DAY_VALIDATION]`
Requirement: The day register is validated on every clock cycle. If the day value is 0, greater than 31, or has a BCD ones digit greater than 9, the day is reset to 1.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_DAY_VALIDATION.sv:80: FAIL: [REQ_DAY_VALIDATION] day_value=32, expected_day=1, got=32
       Time: 40000 Scope: tb_REQ_DAY_VALIDATION.check_day
