### Requirement Group `[REQ_FINAL_RESULT_COMPOSITION]`
Requirement: When enabled, the module produces the final normalized outputs. The
exponent_2 output is set to zero if the shift amount equals 55, otherwise
it takes the adjusted exponent value. The diff_2 output is the normalized
mantissa with a leading zero bit prepended. If the input was normalized
but the output exponent is zero, the result is shifted right by one to
produce a denormalized output.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/fpu_sub__seed0/iterations/iter_1/req_tbs/tb_REQ_FINAL_RESULT_COMPOSITION.sv:75: FAIL: [REQ_FINAL_RESULT_COMPOSITION] diff_2 mismatch. Expected 80000000000000, got 00000000000000
       Time: 46000 Scope: tb_REQ_FINAL_RESULT_COMPOSITION.check_output
