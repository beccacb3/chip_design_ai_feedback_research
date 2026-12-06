### Requirement Group `[REQ_OUTPUT_GENERATION]`
Requirement: When the predictor valid flag is set (and reset is not asserted), the
decoder generates the output sample from the predictor. The output is
saturated to the maximum positive or negative 16-bit value if the
pre-output overflows, otherwise it is set to the lower 16 bits of the
pre-output. The output valid flag is set to indicate a new sample is
available.


### compile feedback
Compilation failed:
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_OUTPUT_GENERATION.sv:18: syntax error
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_OUTPUT_GENERATION.sv:18: error: syntax error localparam list.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_OUTPUT_GENERATION.sv:31: syntax error
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_OUTPUT_GENERATION.sv:31: error: syntax error localparam list.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_OUTPUT_GENERATION.sv:57: warning: task definition for "reset_dut" has an empty port declaration list!
