### Requirement Group `[REQ_REQUEST_STATE_TRANSITIONS]`
Requirement: In each request state, if the corresponding master's request is asserted, the arbiter transitions to that master's grant state; otherwise, it moves to the next request state in round-robin order (REQ_0 -> REQ_1 -> REQ_2 -> REQ_0).


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/wishbonearb__seed0/iterations/iter_1/req_tbs/tb_REQ_REQUEST_STATE_TRANSITIONS.sv:110: FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Expected gnt0=1, got 0
       Time: 25000 Scope: tb_REQ_REQUEST_STATE_TRANSITIONS.check_grant
