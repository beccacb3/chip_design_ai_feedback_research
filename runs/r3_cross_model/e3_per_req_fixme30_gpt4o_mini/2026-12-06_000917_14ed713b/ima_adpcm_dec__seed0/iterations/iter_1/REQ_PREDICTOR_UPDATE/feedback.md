### Requirement Group `[REQ_PREDICTOR_UPDATE]`
Requirement: When inValid is asserted (and reset and inStateLoad are not asserted),
the decoder updates the predictor sample based on the dequantized
difference and the current predictor. The predictor sample is saturated
to the maximum positive or negative value if the corrected prediction
overflows, otherwise it is set to the corrected prediction. The predictor
valid flag is set to indicate a new predictor is available.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_PREDICTOR_UPDATE.sv:82: FAIL: [REQ_PREDICTOR_UPDATE] Expected outSamp to be 7fff, got 7ff2
       Time: 40000 Scope: tb_REQ_PREDICTOR_UPDATE.test_valid_input_positive_overflow
