### Requirement Group `[REQ_YEAR_BCD_VALIDATION]`
Requirement: The year register is validated on every clock cycle. If any BCD digit (ones, tens, or hundreds) is greater than 9, that digit is reset to 0.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_YEAR_BCD_VALIDATION.sv:90: FAIL: [REQ_YEAR_BCD_VALIDATION] year_ones_invalid: Year ones digit = 1, expected 0
       Time: 50000 Scope: tb_REQ_YEAR_BCD_VALIDATION.check_year_bcd
