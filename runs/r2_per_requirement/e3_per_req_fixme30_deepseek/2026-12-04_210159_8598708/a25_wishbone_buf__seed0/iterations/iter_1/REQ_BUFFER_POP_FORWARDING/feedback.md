### Requirement Group `[REQ_BUFFER_POP_FORWARDING]`
Requirement: When the buffer is non-empty and the current output is valid and accepted by the bus,
the buffered request is popped. The read pointer toggles to point to the next buffered
entry, and the buffer used count decrements. This forwards buffered requests to
the bus in FIFO order.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/a25_wishbone_buf__seed0/iterations/iter_0/req_tbs/tb_REQ_BUFFER_POP_FORWARDING.sv:78: FAIL: [REQ_BUFFER_POP_FORWARDING] o_wdata mismatch. Expected deadbeefcafef00d123456789abcdef0, got 11112222333344445555666677778888
       Time: 27000 Scope: tb_REQ_BUFFER_POP_FORWARDING.check_outputs
