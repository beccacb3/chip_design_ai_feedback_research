### Requirement Group `[REQ_RESET_INIT]`
Requirement: When reset is asserted, the decoder must initialize its internal state.
The predictor sample is cleared to zero, the predictor valid flag is
deasserted, the output sample is cleared to zero, the output valid flag
is deasserted, and the step index is cleared to zero.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_RESET_INIT tests...
Test 1: Basic reset initialization
Test 2: Verify internal state cleared
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_RESET_INIT.sv:148: FAIL: [REQ_RESET_INIT] outSamp incorrect after processing with cleared state. Expected 0x0000, Got 0x0001
       Time: 125000 Scope: tb_REQ_RESET_INIT.verify_internal_state_cleared
