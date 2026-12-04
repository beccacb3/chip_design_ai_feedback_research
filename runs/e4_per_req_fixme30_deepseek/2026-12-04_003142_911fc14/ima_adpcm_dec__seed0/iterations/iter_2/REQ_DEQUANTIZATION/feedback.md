### Requirement Group `[REQ_DEQUANTIZATION]`
Requirement: The dequantized difference signal is computed combinationally from the
input ADPCM code and the current step size. The step size is added with
weights based on the lower three bits of the input code.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_DEQUANTIZATION.sv:337: FAIL: [REQ_DEQUANTIZATION] Dequantization mismatch for code 2: expected 8210, got 8223
       Time: 126000 Scope: tb_REQ_DEQUANTIZATION.check_dequantization
