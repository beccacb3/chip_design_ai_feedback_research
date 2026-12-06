### Requirement Group `[REQ_YEAR_BCD_VALIDATION]`
Requirement: The year register is validated on every clock cycle. If any BCD digit (ones, tens, or hundreds) is greater than 9, that digit is reset to 0.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/rtcdate__seed0/iterations/iter_0/req_tbs/tb_REQ_YEAR_BCD_VALIDATION.sv:119: FAIL: [REQ_YEAR_BCD_VALIDATION] year_tens_invalid: expected tens=0, got  1
       Time: 160000 Scope: tb_REQ_YEAR_BCD_VALIDATION.$unm_blk_11
