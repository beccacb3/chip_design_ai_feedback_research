### Requirement Group `[REQ_OUTPUT_INVALID]`
Requirement: When the predictor valid flag is not set (and reset is not asserted),
the output valid flag is cleared, indicating that no new output sample
is available.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_OUTPUT_INVALID.sv:124: FAIL: [REQ_OUTPUT_INVALID] outValid should be 0 after state load but before valid input
       Time: 146000 Scope: tb_REQ_OUTPUT_INVALID
