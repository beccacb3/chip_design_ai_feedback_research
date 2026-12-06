### Requirement Group `[REQ_DEQUANTIZATION]`
Requirement: The dequantized difference signal is computed combinationally from the
input ADPCM code and the current step size. The step size is added with
weights based on the lower three bits of the input code.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing with step_index=0 (step_size=7)
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_DEQUANTIZATION.sv:285: FAIL: [REQ_DEQUANTIZATION] Output mismatch for nibble=0, step_size=    7, predictor=    0. Expected outSamp=0000, got 0001
       Time: 65000 Scope: tb_REQ_DEQUANTIZATION.send_nibble_and_check
