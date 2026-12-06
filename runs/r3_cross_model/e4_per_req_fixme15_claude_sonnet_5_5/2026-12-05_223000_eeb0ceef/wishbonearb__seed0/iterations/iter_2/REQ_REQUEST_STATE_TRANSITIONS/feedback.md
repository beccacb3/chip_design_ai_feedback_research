### Requirement Group `[REQ_REQUEST_STATE_TRANSITIONS]`
Requirement: In each request state, if the corresponding master's request is asserted, the arbiter transitions to that master's grant state; otherwise, it moves to the next request state in round-robin order (REQ_0 -> REQ_1 -> REQ_2 -> REQ_0).


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme15_claude_sonnet_5_5/2026-12-05_223000_eeb0ceef/wishbonearb__seed0/iterations/iter_1/req_tbs/tb_REQ_REQUEST_STATE_TRANSITIONS.sv:69: FAIL: [REQ_REQUEST_STATE_TRANSITIONS] pattern wrong grant 100 exp 001
       Time: 2010000 Scope: tb_REQ_REQUEST_STATE_TRANSITIONS.expect_grant
