### Requirement Group `[REQ_STATE_LOAD]`
Requirement: When inStateLoad is asserted (and reset is not asserted), the decoder
loads the initial predictor sample and step index from the input ports.
The predictor sample is loaded with inPredictSamp shifted left by 3 bits,
the predictor valid flag is cleared, and the step index is loaded with
inStepIndex.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: state_load_asserted
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_STATE_LOAD.sv:202: FAIL: [REQ_STATE_LOAD] For predictor=1234 step= 10, expected outSamp=1234, got 1236
       Time: 55000 Scope: tb_REQ_STATE_LOAD.check_state_load
