### Requirement Group `[REQ_OUTPUT_GENERATION]`
Requirement: When the predictor valid flag is set (and reset is not asserted), the
decoder generates the output sample from the predictor. The output is
saturated to the maximum positive or negative 16-bit value if the
pre-output overflows, otherwise it is set to the lower 16 bits of the
pre-output. The output valid flag is set to indicate a new sample is
available.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_OUTPUT_GENERATION.sv:81: FAIL: [REQ_OUTPUT_GENERATION] output_normal: outSamp = 1, expected 0
       Time: 116000 Scope: tb_REQ_OUTPUT_GENERATION.check_output
