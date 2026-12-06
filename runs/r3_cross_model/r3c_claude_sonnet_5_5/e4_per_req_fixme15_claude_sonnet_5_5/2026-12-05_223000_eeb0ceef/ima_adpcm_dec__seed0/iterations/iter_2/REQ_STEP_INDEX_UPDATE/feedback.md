### Requirement Group `[REQ_STEP_INDEX_UPDATE]`
Requirement: When inValid is asserted (and reset and inStateLoad are not asserted),
the step index is updated based on the pre-step index. The new index is
clamped to the range 0 to 88.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme15_claude_sonnet_5_5/2026-12-05_223000_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_STEP_INDEX_UPDATE.sv:89: FAIL: [REQ_STEP_INDEX_UPDATE] start idx 0 code 0: expected idx 0 (step 7), delta -32769, expected ~-105/8
       Time: 220000 Scope: tb_REQ_STEP_INDEX_UPDATE
