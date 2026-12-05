### Requirement Group `[REQ_DEQUANTIZATION]`
Requirement: The dequantized difference signal is computed combinationally from the
input ADPCM code and the current step size. The step size is added with
weights based on the lower three bits of the input code.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_DEQUANTIZATION.sv:227: FAIL: [REQ_DEQUANTIZATION] Code 0: Expected outSamp 32768, got 1
       Time: 56000 Scope: tb_REQ_DEQUANTIZATION.check_dequant
