### Requirement Group `[REQ_GRANT_MASTER2]`
Requirement: When in GNT_2 state, the arbiter asserts gnt2, selects master 2's inputs via muxSel, and holds the grant while req2 remains asserted. When req2 deasserts, the arbiter deasserts gnt2 and transitions to REQ_0.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/wishbonearb__seed0/iterations/iter_1/req_tbs/tb_REQ_GRANT_MASTER2.sv:43: FAIL: [REQ_GRANT_MASTER2] Master 2 not granted
       Time: 36000 Scope: tb_REQ_GRANT_MASTER2.check_master2_grant
