### Requirement Group `[REQ_SIMULTANEOUS_PUSH_POP]`
Requirement: When a push and pop occur simultaneously (a new request is buffered while an existing
buffered request is forwarded and accepted), the buffer used count remains unchanged
since one entry is added and one is removed.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_SIMULTANEOUS_PUSH_POP testbench
Test 1: Simultaneous push and pop with write requests
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_0/req_tbs/tb_REQ_SIMULTANEOUS_PUSH_POP.sv:251: FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 1: Expected o_ack after simultaneous push/pop
       Time: 85000 Scope: tb_REQ_SIMULTANEOUS_PUSH_POP
