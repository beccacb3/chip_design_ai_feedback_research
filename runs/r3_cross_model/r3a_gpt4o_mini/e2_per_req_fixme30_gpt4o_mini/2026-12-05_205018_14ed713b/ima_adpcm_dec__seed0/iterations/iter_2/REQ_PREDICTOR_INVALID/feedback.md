### Requirement Group `[REQ_PREDICTOR_INVALID]`
Requirement: When no valid input is present and neither reset nor inStateLoad is
asserted, the predictor valid flag is cleared, indicating that no new
predictor sample is available for output generation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_PREDICTOR_INVALID.sv:87: FAIL: [REQ_PREDICTOR_INVALID] outSamp should reflect the loaded predictor sample when no valid input is present.
       Time: 120000 Scope: tb_REQ_PREDICTOR_INVALID
