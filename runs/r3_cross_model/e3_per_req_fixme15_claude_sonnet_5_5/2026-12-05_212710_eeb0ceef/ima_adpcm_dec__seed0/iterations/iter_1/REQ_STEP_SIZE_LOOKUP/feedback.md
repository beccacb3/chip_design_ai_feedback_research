### Requirement Group `[REQ_STEP_SIZE_LOOKUP]`
Requirement: The step size is updated on every clock edge based on the current step
index. The step size is looked up from the IMA ADPCM step size table,
with indices 0 through 88 mapping to the standard table values and any
out-of-range index defaulting to the maximum step size.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme15_claude_sonnet_5_5/2026-12-05_212710_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_STEP_SIZE_LOOKUP.sv:50: FAIL: [REQ_STEP_SIZE_LOOKUP] idx=0 code=7 got 13 exp 11
       Time: 120000 Scope: tb_REQ_STEP_SIZE_LOOKUP.run
