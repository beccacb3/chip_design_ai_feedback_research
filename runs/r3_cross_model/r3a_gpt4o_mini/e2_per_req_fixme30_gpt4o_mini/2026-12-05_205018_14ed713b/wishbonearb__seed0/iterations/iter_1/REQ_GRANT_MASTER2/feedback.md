### Requirement Group `[REQ_GRANT_MASTER2]`
Requirement: When in GNT_2 state, the arbiter asserts gnt2, selects master 2's inputs via muxSel, and holds the grant while req2 remains asserted. When req2 deasserts, the arbiter deasserts gnt2 and transitions to REQ_0.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_GRANT_MASTER2.sv:84: FAIL: [REQ_GRANT_MASTER2] Master 2 should be granted access.
       Time: 20000 Scope: tb_REQ_GRANT_MASTER2.master2_granted_with_request
