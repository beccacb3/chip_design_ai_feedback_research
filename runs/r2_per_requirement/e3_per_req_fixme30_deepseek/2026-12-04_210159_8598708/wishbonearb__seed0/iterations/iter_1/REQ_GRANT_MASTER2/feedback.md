### Requirement Group `[REQ_GRANT_MASTER2]`
Requirement: When in GNT_2 state, the arbiter asserts gnt2, selects master 2's inputs via muxSel, and holds the grant while req2 remains asserted. When req2 deasserts, the arbiter deasserts gnt2 and transitions to REQ_0.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_GRANT_MASTER2.sv:74: FAIL: [REQ_GRANT_MASTER2] master2_granted_with_request - Expected gnt0=0 gnt1=0 gnt2=1, got gnt0=0 gnt1=0 gnt2=0
       Time: 36000 Scope: tb_REQ_GRANT_MASTER2.check_grants
