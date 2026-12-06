### Requirement Group `[REQ_PREDICTOR_INVALID]`
Requirement: When no valid input is present and neither reset nor inStateLoad is
asserted, the predictor valid flag is cleared, indicating that no new
predictor sample is available for output generation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_PREDICTOR_INVALID.sv:107: FAIL: [REQ_PREDICTOR_INVALID] outValid expected 1 after valid input, got 0
       Time: 150000 Scope: tb_REQ_PREDICTOR_INVALID
