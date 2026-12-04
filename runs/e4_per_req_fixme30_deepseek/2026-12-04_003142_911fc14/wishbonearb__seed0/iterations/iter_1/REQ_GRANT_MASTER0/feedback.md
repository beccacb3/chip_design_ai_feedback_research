### Requirement Group `[REQ_GRANT_MASTER0]`
Requirement: When in GNT_0 state, the arbiter asserts gnt0, selects master 0's inputs via muxSel, and holds the grant while req0 remains asserted. When req0 deasserts, the arbiter deasserts gnt0 and transitions to REQ_1.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_GRANT_MASTER0.sv:121: FAIL: [REQ_GRANT_MASTER0] Grant acquisition - gnt0 not asserted
       Time: 26000 Scope: tb_REQ_GRANT_MASTER0.test_grant_acquisition
