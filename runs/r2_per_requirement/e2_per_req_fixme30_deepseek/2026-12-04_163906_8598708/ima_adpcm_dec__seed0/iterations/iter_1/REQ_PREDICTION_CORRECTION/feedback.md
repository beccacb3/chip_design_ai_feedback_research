### Requirement Group `[REQ_PREDICTION_CORRECTION]`
Requirement: The corrected prediction is computed combinationally by adding or
subtracting the dequantized difference from the current predictor,
depending on the sign bit of the input ADPCM code.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_PREDICTION_CORRECTION.sv:78: FAIL: [REQ_PREDICTION_CORRECTION] Output mismatch: expected 1003, got 1001
       Time: 106000 Scope: tb_REQ_PREDICTION_CORRECTION.send_sample
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_PREDICTION_CORRECTION.sv:78: FAIL: [REQ_PREDICTION_CORRECTION] Output mismatch: expected 1003, got 1001
       Time: 106000 Scope: tb_REQ_PREDICTION_CORRECTION.send_sample
