### Requirement Group `[REQ_RESET_INIT]`
Requirement: When reset is asserted, the decoder must initialize its internal state.
The predictor sample is cleared to zero, the predictor valid flag is
deasserted, the output sample is cleared to zero, the output valid flag
is deasserted, and the step index is cleared to zero.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_INIT.sv:83: FAIL: [REQ_RESET_INIT] outValid not asserted after processing input
       Time: 36000 Scope: tb_REQ_RESET_INIT.check_reset_asserted
