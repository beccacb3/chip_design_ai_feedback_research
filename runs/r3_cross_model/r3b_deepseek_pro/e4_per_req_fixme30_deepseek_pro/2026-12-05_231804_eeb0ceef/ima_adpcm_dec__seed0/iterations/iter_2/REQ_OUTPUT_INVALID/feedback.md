### Requirement Group `[REQ_OUTPUT_INVALID]`
Requirement: When the predictor valid flag is not set (and reset is not asserted),
the output valid flag is cleared, indicating that no new output sample
is available.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_OUTPUT_INVALID.sv:135: FAIL: [REQ_OUTPUT_INVALID] After decoding first PCM sample, outValid expected 1 but got 0
       Time: 95000 Scope: tb_REQ_OUTPUT_INVALID
