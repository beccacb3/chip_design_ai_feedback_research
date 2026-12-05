### Requirement Group `[REQ_INPUT_READY]`
Requirement: The inReady output is asserted when the decoder is not holding a valid
predictor, indicating it is ready to accept new input data.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_INPUT_READY.sv:83: FAIL: [REQ_INPUT_READY] inReady not deasserted when predictor is valid
       Time: 56000 Scope: tb_REQ_INPUT_READY.test_not_ready_when_predictor_valid
