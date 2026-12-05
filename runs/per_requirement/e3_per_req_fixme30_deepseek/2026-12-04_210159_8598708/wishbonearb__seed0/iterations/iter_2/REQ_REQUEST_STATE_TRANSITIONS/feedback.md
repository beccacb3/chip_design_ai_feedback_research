### Requirement Group `[REQ_REQUEST_STATE_TRANSITIONS]`
Requirement: In each request state, if the corresponding master's request is asserted, the arbiter transitions to that master's grant state; otherwise, it moves to the next request state in round-robin order (REQ_0 -> REQ_1 -> REQ_2 -> REQ_0).


### compile feedback
Compilation failed:
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/wishbonearb__seed0/iterations/iter_1/req_tbs/tb_REQ_REQUEST_STATE_TRANSITIONS.sv:49: warning: task definition for "reset_dut" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/wishbonearb__seed0/iterations/iter_1/req_tbs/tb_REQ_REQUEST_STATE_TRANSITIONS.sv:67: warning: task definition for "move_to_req0" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/wishbonearb__seed0/iterations/iter_1/req_tbs/tb_REQ_REQUEST_STATE_TRANSITIONS.sv:80: syntax error
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/wishbonearb__seed0/iterations/iter_1/req_tbs/tb_REQ_REQUEST_STATE_TRANSITIONS.sv:86: syntax error
I give up.
