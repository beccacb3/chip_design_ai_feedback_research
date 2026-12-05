### Requirement Group `[REQ_ACK_OWED_MANAGEMENT]`
Requirement: An acknowledgment is owed when a write request is pushed while the output acknowledgment
is not currently asserted. This occurs when a write is buffered but not immediately
acknowledged. The owed acknowledgment is cleared when there is no new request and the
output acknowledgment is asserted, indicating the pending write has been acknowledged.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_ACK_OWED_MANAGEMENT tests...
Checking ack_owed_set scenario...
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/a25_wishbone_buf__seed0/iterations/iter_0/req_tbs/tb_REQ_ACK_OWED_MANAGEMENT.sv:105: FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_set: o_ack should be 1 after pop
       Time: 210000 Scope: tb_REQ_ACK_OWED_MANAGEMENT.check_ack_owed_set
