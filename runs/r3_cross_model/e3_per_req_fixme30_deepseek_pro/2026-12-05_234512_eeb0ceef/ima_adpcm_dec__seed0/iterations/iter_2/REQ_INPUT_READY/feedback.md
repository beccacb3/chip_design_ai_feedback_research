### Requirement Group `[REQ_INPUT_READY]`
Requirement: The inReady output is asserted when the decoder is not holding a valid
predictor, indicating it is ready to accept new input data.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_INPUT_READY.sv:118: FAIL: [REQ_INPUT_READY] After sending PCM, inReady should be 0 (not ready when predictor valid). Got: 1
       Time: 45000 Scope: tb_REQ_INPUT_READY
