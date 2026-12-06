### Requirement Group `[REQ_PREDICTION_CORRECTION]`
Requirement: The corrected prediction is computed combinationally by adding or
subtracting the dequantized difference from the current predictor,
depending on the sign bit of the input ADPCM code.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
=== TEST: REQ_PREDICTION_CORRECTION ===
--- Scenario: subtract_difference ---
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_PREDICTION_CORRECTION.sv:298: FAIL: [REQ_PREDICTION_CORRECTION] subtract_difference: PCM=0x9, expected=0x3d5, got=0x3df
       Time: 95000 Scope: tb_REQ_PREDICTION_CORRECTION
