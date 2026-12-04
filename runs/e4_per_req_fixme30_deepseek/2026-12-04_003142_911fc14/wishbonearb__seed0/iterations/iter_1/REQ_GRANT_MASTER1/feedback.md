### Requirement Group `[REQ_GRANT_MASTER1]`
Requirement: When in GNT_1 state, the arbiter asserts gnt1, selects master 1's inputs via muxSel, and holds the grant while req1 remains asserted. When req1 deasserts, the arbiter deasserts gnt1 and transitions to REQ_2.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_GRANT_MASTER1.sv:85: FAIL: [REQ_GRANT_MASTER1] Master 1 not granted when requested
       Time: 26000 Scope: tb_REQ_GRANT_MASTER1
