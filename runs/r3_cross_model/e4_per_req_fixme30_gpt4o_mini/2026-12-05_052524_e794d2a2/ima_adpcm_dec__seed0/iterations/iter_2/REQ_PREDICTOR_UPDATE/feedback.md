### Requirement Group `[REQ_PREDICTOR_UPDATE]`
Requirement: When inValid is asserted (and reset and inStateLoad are not asserted),
the decoder updates the predictor sample based on the dequantized
difference and the current predictor. The predictor sample is saturated
to the maximum positive or negative value if the corrected prediction
overflows, otherwise it is set to the corrected prediction. The predictor
valid flag is set to indicate a new predictor is available.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_PREDICTOR_UPDATE.sv:100: FAIL: [REQ_PREDICTOR_UPDATE] Unexpected output sample for input: 0010, expected: 8000, got: 0005
       Time: 100000 Scope: tb_REQ_PREDICTOR_UPDATE.test_predictor_update
