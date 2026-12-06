### Requirement Group `[REQ_OUTPUT_GENERATION]`
Requirement: When the predictor valid flag is set (and reset is not asserted), the
decoder generates the output sample from the predictor. The output is
saturated to the maximum positive or negative 16-bit value if the
pre-output overflows, otherwise it is set to the lower 16 bits of the
pre-output. The output valid flag is set to indicate a new sample is
available.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test: output_positive_overflow
PASS: output_positive_overflow test completed
Running test: output_normal
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_OUTPUT_GENERATION.sv:94: FAIL: [REQ_OUTPUT_GENERATION] output_normal: Expected outSamp=4096, got 4097
       Time: 167000 Scope: tb_REQ_OUTPUT_GENERATION.check_output
