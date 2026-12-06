### Requirement Group `[REQ_ACK_OWED_MANAGEMENT]`
Requirement: An acknowledgment is owed when a write request is pushed while the output acknowledgment
is not currently asserted. This occurs when a write is buffered but not immediately
acknowledged. The owed acknowledgment is cleared when there is no new request and the
output acknowledgment is asserted, indicating the pending write has been acknowledged.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting ack_owed_set test
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_0/req_tbs/tb_REQ_ACK_OWED_MANAGEMENT.sv:136: FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_set: Expected o_ack=0 when write is buffered without acceptance
       Time: 35000 Scope: tb_REQ_ACK_OWED_MANAGEMENT
