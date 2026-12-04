### Requirement Group `[REQ_OUTPUT_INVALID]`
Requirement: When the predictor valid flag is not set (and reset is not asserted),
the output valid flag is cleared, indicating that no new output sample
is available.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_OUTPUT_INVALID.sv:110: FAIL: [REQ_OUTPUT_INVALID] outValid should be 1 after state load
       Time: 56000 Scope: tb_REQ_OUTPUT_INVALID
