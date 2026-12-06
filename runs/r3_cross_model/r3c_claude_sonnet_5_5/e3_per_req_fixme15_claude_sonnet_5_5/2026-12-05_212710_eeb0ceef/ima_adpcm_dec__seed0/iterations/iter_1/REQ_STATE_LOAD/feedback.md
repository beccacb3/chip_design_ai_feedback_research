### Requirement Group `[REQ_STATE_LOAD]`
Requirement: When inStateLoad is asserted (and reset is not asserted), the decoder
loads the initial predictor sample and step index from the input ports.
The predictor sample is loaded with inPredictSamp shifted left by 3 bits,
the predictor valid flag is cleared, and the step index is loaded with
inStepIndex.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme15_claude_sonnet_5_5/2026-12-05_212710_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_STATE_LOAD.sv:83: FAIL: [REQ_STATE_LOAD] pred=1000 idx=0 code=9 exp=999 got=997
       Time: 176000 Scope: tb_REQ_STATE_LOAD.decode_check
