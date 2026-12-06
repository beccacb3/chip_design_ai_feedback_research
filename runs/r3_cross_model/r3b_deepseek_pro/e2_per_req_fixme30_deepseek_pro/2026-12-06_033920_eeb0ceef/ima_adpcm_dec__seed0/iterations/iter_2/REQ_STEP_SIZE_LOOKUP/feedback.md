### Requirement Group `[REQ_STEP_SIZE_LOOKUP]`
Requirement: The step size is updated on every clock edge based on the current step
index. The step size is looked up from the IMA ADPCM step size table,
with indices 0 through 88 mapping to the standard table values and any
out-of-range index defaulting to the maximum step size.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_STEP_SIZE_LOOKUP tests...
Test: step_index_zero (index 0)
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_STEP_SIZE_LOOKUP.sv:290: FAIL: [REQ_STEP_SIZE_LOOKUP] Step size mismatch for index 0 with code 1. Expected step size 7, expected output 10, got 3
       Time: 75000 Scope: tb_REQ_STEP_SIZE_LOOKUP.check_step_size
