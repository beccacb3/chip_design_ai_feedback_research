### Requirement Group `[REQ_RESET_INIT]`
Requirement: When reset is asserted, the decoder must initialize its internal state.
The predictor sample is cleared to zero, the predictor valid flag is
deasserted, the output sample is cleared to zero, the output valid flag
is deasserted, and the step index is cleared to zero.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET_INIT.sv:125: FAIL: [REQ_RESET_INIT] Decoding after reset does not use step index 0. Got outSamp=3
       Time: 110000 Scope: tb_REQ_RESET_INIT
