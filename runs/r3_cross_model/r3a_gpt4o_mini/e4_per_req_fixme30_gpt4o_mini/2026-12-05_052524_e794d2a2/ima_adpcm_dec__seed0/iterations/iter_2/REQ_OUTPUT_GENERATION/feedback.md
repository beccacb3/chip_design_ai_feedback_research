### Requirement Group `[REQ_OUTPUT_GENERATION]`
Requirement: When the predictor valid flag is set (and reset is not asserted), the
decoder generates the output sample from the predictor. The output is
saturated to the maximum positive or negative 16-bit value if the
pre-output overflows, otherwise it is set to the lower 16 bits of the
pre-output. The output valid flag is set to indicate a new sample is
available.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_OUTPUT_GENERATION.sv:68: FAIL: [REQ_OUTPUT_GENERATION] Expected outSamp = 0x1234, got outSamp = 0x1237
       Time: 40000 Scope: tb_REQ_OUTPUT_GENERATION
