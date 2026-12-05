### Requirement Group `[REQ_REQUEST_STATE_TRANSITIONS]`
Requirement: In each request state, if the corresponding master's request is asserted, the arbiter transitions to that master's grant state; otherwise, it moves to the next request state in round-robin order (REQ_0 -> REQ_1 -> REQ_2 -> REQ_0).


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: req0_active_in_req0
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_REQUEST_STATE_TRANSITIONS.sv:68: FAIL: [REQ_REQUEST_STATE_TRANSITIONS] req0 active in REQ_0 should grant master 0
       Time: 26000 Scope: tb_REQ_REQUEST_STATE_TRANSITIONS
