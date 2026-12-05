### Requirement Group `[REQ_STEP_SIZE_LOOKUP]`
Requirement: The step size is updated on every clock edge based on the current step
index. The step size is looked up from the IMA ADPCM step size table,
with indices 0 through 88 mapping to the standard table values and any
out-of-range index defaulting to the maximum step size.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing step_index_zero
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_STEP_SIZE_LOOKUP.sv:195: FAIL: [REQ_STEP_SIZE_LOOKUP] Output sample 1 exceeds expected range +/-6 for step size 7
       Time: 56000 Scope: tb_REQ_STEP_SIZE_LOOKUP.send_sample_and_check
