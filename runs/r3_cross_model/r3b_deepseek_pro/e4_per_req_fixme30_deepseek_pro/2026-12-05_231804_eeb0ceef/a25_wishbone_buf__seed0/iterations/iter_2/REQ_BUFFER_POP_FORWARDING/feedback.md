### Requirement Group `[REQ_BUFFER_POP_FORWARDING]`
Requirement: When the buffer is non-empty and the current output is valid and accepted by the bus,
the buffered request is popped. The read pointer toggles to point to the next buffered
entry, and the buffer used count decrements. This forwards buffered requests to
the bus in FIFO order.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: pop_buffered_request
Test: pop_with_multiple_buffered
Test: pop_with_ack_owed
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_1/req_tbs/tb_REQ_BUFFER_POP_FORWARDING.sv:142: FAIL: [REQ_BUFFER_POP_FORWARDING] o_be mismatch. Expected 0004, got ffff
       Time: 366000 Scope: tb_REQ_BUFFER_POP_FORWARDING.check_outputs
