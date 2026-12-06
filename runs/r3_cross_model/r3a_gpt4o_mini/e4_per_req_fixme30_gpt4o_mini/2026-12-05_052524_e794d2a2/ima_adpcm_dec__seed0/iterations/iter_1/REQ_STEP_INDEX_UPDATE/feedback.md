### Requirement Group `[REQ_STEP_INDEX_UPDATE]`
Requirement: When inValid is asserted (and reset and inStateLoad are not asserted),
the step index is updated based on the pre-step index. The new index is
clamped to the range 0 to 88.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_STEP_INDEX_UPDATE.sv:82: FAIL: [REQ_STEP_INDEX_UPDATE] Expected step index 0, got 50
       Time: 30000 Scope: tb_REQ_STEP_INDEX_UPDATE.test_step_index_update
