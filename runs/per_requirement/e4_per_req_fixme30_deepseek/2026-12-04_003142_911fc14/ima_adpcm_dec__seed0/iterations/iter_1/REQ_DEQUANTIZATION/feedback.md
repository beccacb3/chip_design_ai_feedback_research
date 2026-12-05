### Requirement Group `[REQ_DEQUANTIZATION]`
Requirement: The dequantized difference signal is computed combinationally from the
input ADPCM code and the current step size. The step size is added with
weights based on the lower three bits of the input code.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_DEQUANTIZATION.sv:215: FAIL: [REQ_DEQUANTIZATION] Dequantization mismatch for code 0: expected 4096, got 4098
       Time: 66000 Scope: tb_REQ_DEQUANTIZATION.check_dequantization
