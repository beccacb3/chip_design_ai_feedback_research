### Requirement Group `[REQ_STATE_LOAD]`
Requirement: When inStateLoad is asserted (and reset is not asserted), the decoder
loads the initial predictor sample and step index from the input ports.
The predictor sample is loaded with inPredictSamp shifted left by 3 bits,
the predictor valid flag is cleared, and the step index is loaded with
inStepIndex.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
ps=32767 si=88 code=7 exp=32767 got=-32768
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme15_claude_sonnet_5_5/2026-12-05_202706_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_STATE_LOAD.sv:37: FAIL: [REQ_STATE_LOAD] put mismatch, loaded state wrong
       Time: 630000 Scope: tb_REQ_STATE_LOAD.fail
