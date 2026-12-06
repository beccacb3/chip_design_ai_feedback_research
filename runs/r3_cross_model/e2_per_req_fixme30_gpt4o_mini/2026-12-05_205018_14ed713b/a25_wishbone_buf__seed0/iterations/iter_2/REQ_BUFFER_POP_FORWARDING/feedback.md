### Requirement Group `[REQ_BUFFER_POP_FORWARDING]`
Requirement: When the buffer is non-empty and the current output is valid and accepted by the bus,
the buffered request is popped. The read pointer toggles to point to the next buffered
entry, and the buffer used count decrements. This forwards buffered requests to
the bus in FIFO order.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/a25_wishbone_buf__seed0/iterations/iter_1/req_tbs/tb_REQ_BUFFER_POP_FORWARDING.sv:83: FAIL: [REQ_BUFFER_POP_FORWARDING] pop_buffered_request: Output mismatch after buffering.
       Time: 25000 Scope: tb_REQ_BUFFER_POP_FORWARDING
