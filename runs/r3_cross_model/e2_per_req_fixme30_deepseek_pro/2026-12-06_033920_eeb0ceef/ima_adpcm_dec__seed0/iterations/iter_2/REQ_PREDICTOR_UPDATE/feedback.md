### Requirement Group `[REQ_PREDICTOR_UPDATE]`
Requirement: When inValid is asserted (and reset and inStateLoad are not asserted),
the decoder updates the predictor sample based on the dequantized
difference and the current predictor. The predictor sample is saturated
to the maximum positive or negative value if the corrected prediction
overflows, otherwise it is set to the corrected prediction. The predictor
valid flag is set to indicate a new predictor is available.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_PREDICTOR_UPDATE.sv:269: FAIL: [REQ_PREDICTOR_UPDATE] valid_input_normal: outSamp mismatch. Expected   1011, got  1012
       Time: 65000 Scope: tb_REQ_PREDICTOR_UPDATE.drive_and_check
