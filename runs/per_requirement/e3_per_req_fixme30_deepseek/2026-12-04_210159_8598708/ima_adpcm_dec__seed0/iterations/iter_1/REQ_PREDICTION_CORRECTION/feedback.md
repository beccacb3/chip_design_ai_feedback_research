### Requirement Group `[REQ_PREDICTION_CORRECTION]`
Requirement: The corrected prediction is computed combinationally by adding or
subtracting the dequantized difference from the current predictor,
depending on the sign bit of the input ADPCM code.


### compile feedback
Compilation failed:
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_PREDICTION_CORRECTION.sv:38: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_PREDICTION_CORRECTION.sv:134: error: Cannot assign to array step_table. Did you forget a word index?
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_PREDICTION_CORRECTION.sv:98: error: Cannot assign to array step_table. Did you forget a word index?
2 error(s) during elaboration.
