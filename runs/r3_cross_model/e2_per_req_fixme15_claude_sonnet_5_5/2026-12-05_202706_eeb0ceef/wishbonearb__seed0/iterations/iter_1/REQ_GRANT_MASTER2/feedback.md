### Requirement Group `[REQ_GRANT_MASTER2]`
Requirement: When in GNT_2 state, the arbiter asserts gnt2, selects master 2's inputs via muxSel, and holds the grant while req2 remains asserted. When req2 deasserts, the arbiter deasserts gnt2 and transitions to REQ_0.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme15_claude_sonnet_5_5/2026-12-05_202706_eeb0ceef/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_GRANT_MASTER2.sv:18: FAIL: [REQ_GRANT_MASTER2] ed after release (gnt0 expected)
       Time: 206000 Scope: tb_REQ_GRANT_MASTER2.fail
