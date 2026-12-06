### Requirement Group `[REQ_RESET_INIT]`
Requirement: When reset is asserted, the decoder must initialize its internal state.
The predictor sample is cleared to zero, the predictor valid flag is
deasserted, the output sample is cleared to zero, the output valid flag
is deasserted, and the step index is cleared to zero.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET_INIT.sv:47: FAIL: [REQ_RESET_INIT] Input ready not deasserted after reset
       Time: 30000 Scope: tb_REQ_RESET_INIT.check_reset_state
