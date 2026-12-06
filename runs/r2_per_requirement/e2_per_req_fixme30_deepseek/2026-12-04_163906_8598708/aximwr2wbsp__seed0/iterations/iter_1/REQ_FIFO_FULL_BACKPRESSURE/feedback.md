### Requirement Group `[REQ_FIFO_FULL_BACKPRESSURE]`
Requirement: The module must assert awready and wready only when the corresponding
FIFO has space available. If either the address or data FIFO is full,
the module must not accept new address or data beats, preventing
overflow.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
PASS: [REQ_FIFO_FULL_BACKPRESSURE] w_ready_when_space
PASS: [REQ_FIFO_FULL_BACKPRESSURE] aw_ready_when_space
PASS: [REQ_FIFO_FULL_BACKPRESSURE] aw_ready_when_space
PASS: [REQ_FIFO_FULL_BACKPRESSURE] w_ready_when_space
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_FIFO_FULL_BACKPRESSURE.sv:235: FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready asserted when address FIFO is full
       Time: 365000 Scope: tb_REQ_FIFO_FULL_BACKPRESSURE
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_FIFO_FULL_BACKPRESSURE.sv:271: FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready asserted when data FIFO is full
       Time: 365000 Scope: tb_REQ_FIFO_FULL_BACKPRESSURE
