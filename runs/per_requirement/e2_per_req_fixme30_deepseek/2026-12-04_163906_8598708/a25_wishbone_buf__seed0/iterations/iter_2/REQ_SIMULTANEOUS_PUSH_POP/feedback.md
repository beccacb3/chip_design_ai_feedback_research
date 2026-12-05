### Requirement Group `[REQ_SIMULTANEOUS_PUSH_POP]`
Requirement: When a push and pop occur simultaneously (a new request is buffered while an existing
buffered request is forwarded and accepted), the buffer used count remains unchanged
since one entry is added and one is removed.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/a25_wishbone_buf__seed0/iterations/iter_1/req_tbs/tb_REQ_SIMULTANEOUS_PUSH_POP.sv:58: FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Timeout waiting for acknowledgment
       Time: 126000 Scope: tb_REQ_SIMULTANEOUS_PUSH_POP.wait_for_ack
