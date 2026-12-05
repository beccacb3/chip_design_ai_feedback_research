### Requirement Group `[REQ_BUFFER_POP_FORWARDING]`
Requirement: When the buffer is non-empty and the current output is valid and accepted by the bus,
the buffered request is popped. The read pointer toggles to point to the next buffered
entry, and the buffer used count decrements. This forwards buffered requests to
the bus in FIFO order.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test: pop_buffered_request
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/a25_wishbone_buf__seed0/iterations/iter_1/req_tbs/tb_REQ_BUFFER_POP_FORWARDING.sv:104: FAIL: [REQ_BUFFER_POP_FORWARDING] Timeout waiting for ack
       Time: 265000 Scope: tb_REQ_BUFFER_POP_FORWARDING.wait_for_ack
