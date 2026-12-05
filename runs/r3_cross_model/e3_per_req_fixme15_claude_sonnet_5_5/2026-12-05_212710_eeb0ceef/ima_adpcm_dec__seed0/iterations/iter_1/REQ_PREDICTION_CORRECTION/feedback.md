### Requirement Group `[REQ_PREDICTION_CORRECTION]`
Requirement: The corrected prediction is computed combinationally by adding or
subtracting the dequantized difference from the current predictor,
depending on the sign bit of the input ADPCM code.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme15_claude_sonnet_5_5/2026-12-05_212710_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_PREDICTION_CORRECTION.sv:76: FAIL: [REQ_PREDICTION_CORRECTION] code 0 exp 0000 got 0001
       Time: 76000 Scope: tb_REQ_PREDICTION_CORRECTION.send
