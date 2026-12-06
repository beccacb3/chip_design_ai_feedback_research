### Requirement Group `[REQ_FIFO_FULL_BACKPRESSURE]`
Requirement: The module must assert awready and wready only when the corresponding
FIFO has space available. If either the address or data FIFO is full,
the module must not accept new address or data beats, preventing
overflow.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing aw_ready_when_space...
Testing w_ready_when_space...
Testing aw_fifo_full...
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_FIFO_FULL_BACKPRESSURE.sv:361: FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Test timeout
       Time: 100000000 Scope: tb_REQ_FIFO_FULL_BACKPRESSURE
