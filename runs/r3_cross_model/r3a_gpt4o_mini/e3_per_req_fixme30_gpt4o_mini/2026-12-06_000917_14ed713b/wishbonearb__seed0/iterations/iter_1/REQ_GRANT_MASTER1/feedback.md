### Requirement Group `[REQ_GRANT_MASTER1]`
Requirement: When in GNT_1 state, the arbiter asserts gnt1, selects master 1's inputs via muxSel, and holds the grant while req1 remains asserted. When req1 deasserts, the arbiter deasserts gnt1 and transitions to REQ_2.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_GRANT_MASTER1.sv:80: FAIL: [REQ_GRANT_MASTER1] gnt1 should be asserted when req1 is asserted.
       Time: 20000 Scope: tb_REQ_GRANT_MASTER1.master1_granted_with_request
