### Requirement Group `[REQ_ACK_OWED_MANAGEMENT]`
Requirement: An acknowledgment is owed when a write request is pushed while the output acknowledgment
is not currently asserted. This occurs when a write is buffered but not immediately
acknowledged. The owed acknowledgment is cleared when there is no new request and the
output acknowledgment is asserted, indicating the pending write has been acknowledged.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting Test 1: ack_owed_set
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_0/req_tbs/tb_REQ_ACK_OWED_MANAGEMENT.sv:88: FAIL: [REQ_ACK_OWED_MANAGEMENT] Test 1: o_ack should be 0 when write is buffered without acceptance
       Time: 55000 Scope: tb_REQ_ACK_OWED_MANAGEMENT
