### Requirement Group `[REQ_SIMULTANEOUS_PUSH_POP]`
Requirement: When a push and pop occur simultaneously (a new request is buffered while an existing
buffered request is forwarded and accepted), the buffer used count remains unchanged
since one entry is added and one is removed.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/a25_wishbone_buf__seed0/iterations/iter_0/req_tbs/tb_REQ_SIMULTANEOUS_PUSH_POP.sv:101: FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Buffer used count should remain unchanged.
       Time: 45000 Scope: tb_REQ_SIMULTANEOUS_PUSH_POP
