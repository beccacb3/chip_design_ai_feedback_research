### Requirement Group `[REQ_INPUT_READY]`
Requirement: The inReady output is asserted when the decoder is not holding a valid
predictor, indicating it is ready to accept new input data.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_INPUT_READY.sv:126: FAIL: [REQ_INPUT_READY] After processing a sample, inReady should be 0 (not_ready_when_predictor_valid). Got: 1
       Time: 75000 Scope: tb_REQ_INPUT_READY
