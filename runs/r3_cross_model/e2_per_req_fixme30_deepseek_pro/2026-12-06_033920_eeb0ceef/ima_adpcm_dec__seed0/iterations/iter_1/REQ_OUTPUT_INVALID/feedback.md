### Requirement Group `[REQ_OUTPUT_INVALID]`
Requirement: When the predictor valid flag is not set (and reset is not asserted),
the output valid flag is cleared, indicating that no new output sample
is available.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_OUTPUT_INVALID.sv:175: FAIL: [REQ_OUTPUT_INVALID] After processing a sample, outValid expected 0, got 1
       Time: 85000 Scope: tb_REQ_OUTPUT_INVALID
