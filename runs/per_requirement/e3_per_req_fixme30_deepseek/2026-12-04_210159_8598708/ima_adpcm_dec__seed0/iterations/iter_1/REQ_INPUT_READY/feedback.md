### Requirement Group `[REQ_INPUT_READY]`
Requirement: The inReady output is asserted when the decoder is not holding a valid
predictor, indicating it is ready to accept new input data.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_INPUT_READY tests...
  [REQ_INPUT_READY] Testing ready_when_no_predictor...
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_INPUT_READY.sv:101: FAIL: [REQ_INPUT_READY] inReady asserted after state load (got 1)
       Time: 32000 Scope: tb_REQ_INPUT_READY.test_ready_when_no_predictor
