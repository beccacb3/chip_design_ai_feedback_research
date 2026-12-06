### Requirement Group `[REQ_STEP_SIZE_LOOKUP]`
Requirement: The step size is updated on every clock edge based on the current step
index. The step size is looked up from the IMA ADPCM step size table,
with indices 0 through 88 mapping to the standard table values and any
out-of-range index defaulting to the maximum step size.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test_step_index_zero...
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_STEP_SIZE_LOOKUP.sv:244: FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_zero PCM=0: Expected outSamp=100, got 101
       Time: 95000 Scope: tb_REQ_STEP_SIZE_LOOKUP.test_step_index_zero
