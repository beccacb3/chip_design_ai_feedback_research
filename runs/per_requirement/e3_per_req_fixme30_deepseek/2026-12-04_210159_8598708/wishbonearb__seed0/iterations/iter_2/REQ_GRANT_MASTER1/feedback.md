### Requirement Group `[REQ_GRANT_MASTER1]`
Requirement: When in GNT_1 state, the arbiter asserts gnt1, selects master 1's inputs via muxSel, and holds the grant while req1 remains asserted. When req1 deasserts, the arbiter deasserts gnt1 and transitions to REQ_2.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/wishbonearb__seed0/iterations/iter_1/req_tbs/tb_REQ_GRANT_MASTER1.sv:61: FAIL: [REQ_GRANT_MASTER1] Master 1 not granted
       Time: 56000 Scope: tb_REQ_GRANT_MASTER1.check_master1_grant
