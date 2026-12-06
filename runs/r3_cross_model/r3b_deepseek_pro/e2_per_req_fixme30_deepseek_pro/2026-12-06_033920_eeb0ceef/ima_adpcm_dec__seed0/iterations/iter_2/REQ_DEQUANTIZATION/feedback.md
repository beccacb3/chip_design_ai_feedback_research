### Requirement Group `[REQ_DEQUANTIZATION]`
Requirement: The dequantized difference signal is computed combinationally from the
input ADPCM code and the current step size. The step size is added with
weights based on the lower three bits of the input code.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_DEQUANTIZATION.sv:234: FAIL: [REQ_DEQUANTIZATION] Dequantization mismatch. pcm=0, step_idx=0, step=7, exp_dequant=0, exp_out=0, got outSamp=1
       Time: 110000 Scope: tb_REQ_DEQUANTIZATION.test_dequant
