### Requirement Group `[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]`
Requirement: When enabled, the module normalizes the subtraction result by shifting it
left by the detected shift amount. The exponent is adjusted by subtracting
the shift amount from the larger exponent. If the shift amount exceeds the
larger exponent, the result is shifted by the exponent amount and the
exponent is set to zero. The diff_shift_2 register holds the shift amount
from the previous cycle for this computation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme15_claude_sonnet_5_5/2026-12-05_223000_eeb0ceef/fpu_sub__seed0/iterations/iter_1/req_tbs/tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.sv:64: FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] diff_2 got 40000000000000 exp 80000000000000 (ea=400 eb=400 ma=8000000000000 mb=4000000000000)
       Time: 230000 Scope: tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.run
