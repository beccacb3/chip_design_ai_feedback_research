### Requirement Group `[REQ_DEQUANTIZATION]`
Requirement: The dequantized difference signal is computed combinationally from the
input ADPCM code and the current step size. The step size is added with
weights based on the lower three bits of the input code.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme15_claude_sonnet_5_5/2026-12-05_212710_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_DEQUANTIZATION.sv:62: FAIL: [REQ_DEQUANTIZATION] idx=0 code=0 exp=1000 got=1001
       Time: 70000 Scope: tb_REQ_DEQUANTIZATION.run
