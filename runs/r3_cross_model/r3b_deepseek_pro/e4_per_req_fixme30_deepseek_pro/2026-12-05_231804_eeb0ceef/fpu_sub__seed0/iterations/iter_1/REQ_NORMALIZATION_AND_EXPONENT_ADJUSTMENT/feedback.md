### Requirement Group `[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]`
Requirement: When enabled, the module normalizes the subtraction result by shifting it
left by the detected shift amount. The exponent is adjusted by subtracting
the shift amount from the larger exponent. If the shift amount exceeds the
larger exponent, the result is shifted by the exponent amount and the
exponent is set to zero. The diff_shift_2 register holds the shift amount
from the previous cycle for this computation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
=== Starting REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT Tests ===
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:111: FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] normal_shift: exponent_2 mismatch. Expected 1022 (0x3fe), got    0 (0x000)
       Time: 60000 Scope: tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.check_subtraction
