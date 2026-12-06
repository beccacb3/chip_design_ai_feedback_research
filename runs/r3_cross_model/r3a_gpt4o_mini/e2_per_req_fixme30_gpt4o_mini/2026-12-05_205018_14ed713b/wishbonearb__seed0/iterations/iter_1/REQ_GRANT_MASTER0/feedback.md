### Requirement Group `[REQ_GRANT_MASTER0]`
Requirement: When in GNT_0 state, the arbiter asserts gnt0, selects master 0's inputs via muxSel, and holds the grant while req0 remains asserted. When req0 deasserts, the arbiter deasserts gnt0 and transitions to REQ_1.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_GRANT_MASTER0.sv:79: FAIL: [REQ_GRANT_MASTER0] Master 0 should be granted access.
       Time: 20000 Scope: tb_REQ_GRANT_MASTER0.master0_granted_with_request
