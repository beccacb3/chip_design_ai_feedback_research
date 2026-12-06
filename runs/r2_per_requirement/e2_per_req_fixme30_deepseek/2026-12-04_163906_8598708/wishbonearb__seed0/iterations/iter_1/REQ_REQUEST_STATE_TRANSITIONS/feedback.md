### Requirement Group `[REQ_REQUEST_STATE_TRANSITIONS]`
Requirement: In each request state, if the corresponding master's request is asserted, the arbiter transitions to that master's grant state; otherwise, it moves to the next request state in round-robin order (REQ_0 -> REQ_1 -> REQ_2 -> REQ_0).


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: req0_active_in_req0
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/wishbonearb__seed0/iterations/iter_0/req_tbs/tb_REQ_REQUEST_STATE_TRANSITIONS.sv:169: FAIL: [REQ_REQUEST_STATE_TRANSITIONS] req0 active in REQ_0 should grant master 0. Expected gnt0=0 gnt1=1 gnt2=0, got gnt0=0 gnt1=0 gnt2=0
       Time: 26000 Scope: tb_REQ_REQUEST_STATE_TRANSITIONS.check_grant
