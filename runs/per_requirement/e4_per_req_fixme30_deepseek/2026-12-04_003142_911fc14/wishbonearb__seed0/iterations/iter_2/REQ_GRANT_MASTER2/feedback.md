### Requirement Group `[REQ_GRANT_MASTER2]`
Requirement: When in GNT_2 state, the arbiter asserts gnt2, selects master 2's inputs via muxSel, and holds the grant while req2 remains asserted. When req2 deasserts, the arbiter deasserts gnt2 and transitions to REQ_0.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_GRANT_MASTER2 tests
  Running master2_granted_with_request
  Running master2_granted_request_released
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/wishbonearb__seed0/iterations/iter_1/req_tbs/tb_REQ_GRANT_MASTER2.sv:160: FAIL: [REQ_GRANT_MASTER2] did not transition to REQ_0 after grant release
       Time: 156000 Scope: tb_REQ_GRANT_MASTER2.test_master2_granted_request_released
