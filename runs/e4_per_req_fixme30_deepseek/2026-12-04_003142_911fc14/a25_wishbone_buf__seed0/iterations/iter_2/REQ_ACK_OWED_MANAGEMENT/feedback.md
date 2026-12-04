### Requirement Group `[REQ_ACK_OWED_MANAGEMENT]`
Requirement: An acknowledgment is owed when a write request is pushed while the output acknowledgment
is not currently asserted. This occurs when a write is buffered but not immediately
acknowledged. The owed acknowledgment is cleared when there is no new request and the
output acknowledgment is asserted, indicating the pending write has been acknowledged.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/a25_wishbone_buf__seed0/iterations/iter_1/req_tbs/tb_REQ_ACK_OWED_MANAGEMENT.sv:69: FAIL: [REQ_ACK_OWED_MANAGEMENT] Timeout waiting for o_ack
       Time: 245000 Scope: tb_REQ_ACK_OWED_MANAGEMENT.wait_for_ack
