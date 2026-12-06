### Requirement Group `[REQ_STEP_INDEX_UPDATE]`
Requirement: When inValid is asserted (and reset and inStateLoad are not asserted),
the step index is updated based on the pre-step index. The new index is
clamped to the range 0 to 88.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ima_adpcm_dec__seed0/iterations/iter_1/req_tbs/tb_REQ_STEP_INDEX_UPDATE.sv:93: FAIL: [REQ_STEP_INDEX_UPDATE] Expected step index 88, got 0
       Time: 40000 Scope: tb_REQ_STEP_INDEX_UPDATE.test_step_index_update
