### Requirement Group `[REQ_GRANT_MASTER1]`
Requirement: When in GNT_1 state, the arbiter asserts gnt1, selects master 1's inputs via muxSel, and holds the grant while req1 remains asserted. When req1 deasserts, the arbiter deasserts gnt1 and transitions to REQ_2.


### compile feedback
Compilation failed:
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/wishbonearb__seed0/iterations/iter_1/req_tbs/tb_REQ_GRANT_MASTER1.sv:53: error: Cannot "return" from tasks.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/wishbonearb__seed0/iterations/iter_1/req_tbs/tb_REQ_GRANT_MASTER1.sv:54: error: Cannot "return" from tasks.
2 error(s) during elaboration.
