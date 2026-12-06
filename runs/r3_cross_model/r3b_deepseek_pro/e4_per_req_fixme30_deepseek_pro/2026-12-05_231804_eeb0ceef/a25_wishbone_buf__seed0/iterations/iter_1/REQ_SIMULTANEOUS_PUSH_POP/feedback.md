### Requirement Group `[REQ_SIMULTANEOUS_PUSH_POP]`
Requirement: When a push and pop occur simultaneously (a new request is buffered while an existing
buffered request is forwarded and accepted), the buffer used count remains unchanged
since one entry is added and one is removed.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_0/req_tbs/tb_REQ_SIMULTANEOUS_PUSH_POP.sv:131: FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Expected o_ack after first write request buffered
       Time: 55000 Scope: tb_REQ_SIMULTANEOUS_PUSH_POP
