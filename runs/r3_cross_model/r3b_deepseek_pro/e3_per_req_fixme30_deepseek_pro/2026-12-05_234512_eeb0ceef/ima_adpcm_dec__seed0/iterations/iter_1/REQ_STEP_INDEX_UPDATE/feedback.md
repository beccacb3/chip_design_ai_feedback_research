### Requirement Group `[REQ_STEP_INDEX_UPDATE]`
Requirement: When inValid is asserted (and reset and inStateLoad are not asserted),
the step index is updated based on the pre-step index. The new index is
clamped to the range 0 to 88.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_STEP_INDEX_UPDATE tests...
  Test: step_index_normal
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ima_adpcm_dec__seed0/iterations/iter_0/req_tbs/tb_REQ_STEP_INDEX_UPDATE.sv:361: FAIL: [REQ_STEP_INDEX_UPDATE] step_index_normal: outSamp mismatch. Expected 1126, got 1379
       Time: 65000 Scope: tb_REQ_STEP_INDEX_UPDATE.test_step_index_normal
