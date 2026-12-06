### Requirement Group `[REQ_OUTPUT_GENERATION]`
Requirement: When the predictor valid flag is set (and reset is not asserted), the
decoder generates the output sample from the predictor. The output is
saturated to the maximum positive or negative 16-bit value if the
pre-output overflows, otherwise it is set to the lower 16 bits of the
pre-output. The output valid flag is set to indicate a new sample is
available.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme15_claude_sonnet_5_5/2026-12-05_223000_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_OUTPUT_GENERATION.sv:66: FAIL: [REQ_OUTPUT_GENERATION] p=32760 i=10 c=1 outSamp=32767 expected=32766
       Time: 460000 Scope: tb_REQ_OUTPUT_GENERATION.one
