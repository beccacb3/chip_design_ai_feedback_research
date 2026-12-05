### Requirement Group `[REQ_FINAL_RESULT_COMPOSITION]`
Requirement: When enabled, the module produces the final normalized outputs. The
exponent_2 output is set to zero if the shift amount equals 55, otherwise
it takes the adjusted exponent value. The diff_2 output is the normalized
mantissa with a leading zero bit prepended. If the input was normalized
but the output exponent is zero, the result is shifted right by one to
produce a denormalized output.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fpu_sub__seed0/iterations/iter_1/req_tbs/tb_REQ_FINAL_RESULT_COMPOSITION.sv:70: FAIL: [REQ_FINAL_RESULT_COMPOSITION] Normal output exponent mismatch
       Time: 30000 Scope: tb_REQ_FINAL_RESULT_COMPOSITION.normal_output
