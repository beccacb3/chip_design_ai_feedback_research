### Requirement Group `[REQ_PREDICTION_CORRECTION]`
Requirement: The corrected prediction is computed combinationally by adding or
subtracting the dequantized difference from the current predictor,
depending on the sign bit of the input ADPCM code.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme15_claude_sonnet_5_5/2026-12-05_212710_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_PREDICTION_CORRECTION.sv:81: FAIL: [REQ_PREDICTION_CORRECTION] asymmetric p=0 s=50 c=0 add_diff=110 sub_out=-109
       Time: 5040000 Scope: tb_REQ_PREDICTION_CORRECTION
