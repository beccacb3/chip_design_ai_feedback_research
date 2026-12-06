### Requirement Group `[REQ_PREDICTION_CORRECTION]`
Requirement: The corrected prediction is computed combinationally by adding or
subtracting the dequantized difference from the current predictor,
depending on the sign bit of the input ADPCM code.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
=== TEST: REQ_PREDICTION_CORRECTION ===
Testing prediction correction: add_difference and subtract_difference scenarios
Test 1: ADD difference scenario
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_PREDICTION_CORRECTION.sv:278: FAIL: [REQ_PREDICTION_CORRECTION] Output sample mismatch. PCM=0x3, Expected=0x1f61, Got=0x3f9
       Time: 95000 Scope: tb_REQ_PREDICTION_CORRECTION.send_and_check
