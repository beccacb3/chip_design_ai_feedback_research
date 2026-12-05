### Requirement Group `[REQ_INPUT_READY]`
Requirement: The inReady output is asserted when the decoder is not holding a valid
predictor, indicating it is ready to accept new input data.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing: ready_when_no_predictor
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_INPUT_READY.sv:102: FAIL: [REQ_INPUT_READY] inReady not deasserted after loading predictor state
       Time: 57000 Scope: tb_REQ_INPUT_READY.test_ready_when_no_predictor
