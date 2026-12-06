### Requirement Group `[REQ_DEQUANTIZATION]`
Requirement: The dequantized difference signal is computed combinationally from the
input ADPCM code and the current step size. The step size is added with
weights based on the lower three bits of the input code.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_DEQUANTIZATION.sv:73: FAIL: [REQ_DEQUANTIZATION] outValid not asserted for inPCM = 0
       Time: 30000 Scope: tb_REQ_DEQUANTIZATION.$ivl_for_loop0
