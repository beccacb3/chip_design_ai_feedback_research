### Requirement Group `[REQ_PREDICTOR_INVALID]`
Requirement: When no valid input is present and neither reset nor inStateLoad is
asserted, the predictor valid flag is cleared, indicating that no new
predictor sample is available for output generation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_PREDICTOR_INVALID.sv:126: FAIL: [REQ_PREDICTOR_INVALID] outValid should be 0 immediately after valid input is deasserted
       Time: 206000 Scope: tb_REQ_PREDICTOR_INVALID
