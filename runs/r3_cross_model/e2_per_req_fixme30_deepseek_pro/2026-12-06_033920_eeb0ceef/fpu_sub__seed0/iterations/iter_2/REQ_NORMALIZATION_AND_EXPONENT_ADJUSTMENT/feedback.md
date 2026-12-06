### Requirement Group `[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]`
Requirement: When enabled, the module normalizes the subtraction result by shifting it
left by the detected shift amount. The exponent is adjusted by subtracting
the shift amount from the larger exponent. If the shift amount exceeds the
larger exponent, the result is shifted by the exponent amount and the
exponent is set to zero. The diff_shift_2 register holds the shift amount
from the previous cycle for this computation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 0 FAIL:          normal_shift: 2.0 - 1.0
  Expected diff_2 = 80000000000000, got 00000000000000
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/fpu_sub__seed0/iterations/iter_1/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:102: FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] diff_2 mismatch
       Time: 125000 Scope: tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.drive_and_check
