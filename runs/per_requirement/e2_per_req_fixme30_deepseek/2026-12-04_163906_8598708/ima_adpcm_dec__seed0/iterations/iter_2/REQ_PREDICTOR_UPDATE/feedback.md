### Requirement Group `[REQ_PREDICTOR_UPDATE]`
Requirement: When inValid is asserted (and reset and inStateLoad are not asserted),
the decoder updates the predictor sample based on the dequantized
difference and the current predictor. The predictor sample is saturated
to the maximum positive or negative value if the corrected prediction
overflows, otherwise it is set to the corrected prediction. The predictor
valid flag is set to indicate a new predictor is available.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing positive overflow scenario...
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_PREDICTOR_UPDATE.sv:229: FAIL: [REQ_PREDICTOR_UPDATE] valid_input_positive_overflow: outValid not asserted after valid input
       Time: 26000 Scope: tb_REQ_PREDICTOR_UPDATE.send_code_and_check
