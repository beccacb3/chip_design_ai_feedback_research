### Requirement Group `[REQ_STATE_LOAD]`
Requirement: When inStateLoad is asserted (and reset is not asserted), the decoder
loads the initial predictor sample and step index from the input ports.
The predictor sample is loaded with inPredictSamp shifted left by 3 bits,
the predictor valid flag is cleared, and the step index is loaded with
inStepIndex.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: state_load_asserted
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_STATE_LOAD.sv:256: FAIL: [REQ_STATE_LOAD] outValid did not assert after feeding valid data post state load
       Time: 75000 Scope: tb_REQ_STATE_LOAD.verify_state_load_via_decode
