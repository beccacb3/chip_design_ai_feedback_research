### Requirement Group `[REQ_OUTPUT_GENERATION]`
Requirement: When the predictor valid flag is set (and reset is not asserted), the
decoder generates the output sample from the predictor. The output is
saturated to the maximum positive or negative 16-bit value if the
pre-output overflows, otherwise it is set to the lower 16 bits of the
pre-output. The output valid flag is set to indicate a new sample is
available.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: output_normal
Test 1: output_normal
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_OUTPUT_GENERATION.sv:676: FAIL: [REQ_OUTPUT_GENERATION] Output mismatch. Got 0070, expected 8000 (code=2, pred_19=0000006f, step_idx=          9)
       Time: 90000 Scope: tb_REQ_OUTPUT_GENERATION.feed_code_19
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_OUTPUT_GENERATION.sv:248: FAIL: [REQ_OUTPUT_GENERATION] Output mismatch. Got 0070, expected 001b (code=2, pred=001b, step_idx=  9)
       Time: 90000 Scope: tb_REQ_OUTPUT_GENERATION.feed_code
