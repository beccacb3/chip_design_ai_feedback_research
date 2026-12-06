### Requirement Group `[REQ_PREDICTION_CORRECTION]`
Requirement: The corrected prediction is computed combinationally by adding or
subtracting the dequantized difference from the current predictor,
depending on the sign bit of the input ADPCM code.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
=== TEST: REQ_PREDICTION_CORRECTION ===
--- Scenario: subtract_difference ---
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_PREDICTION_CORRECTION.sv:281: FAIL: [REQ_PREDICTION_CORRECTION] outSamp mismatch: got 0xfe, expected 0x102 (PCM=0x8, pred=0x100, step_idx=10)
       Time: 75000 Scope: tb_REQ_PREDICTION_CORRECTION.send_and_check
