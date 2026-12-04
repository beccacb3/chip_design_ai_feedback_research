### Requirement Group `[REQ_FIFO_FULL_BACKPRESSURE]`
Requirement: The module must assert awready and wready only when the corresponding
FIFO has space available. If either the address or data FIFO is full,
the module must not accept new address or data beats, preventing
overflow.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting test: aw_ready_when_space
Test aw_ready_when_space passed
Starting test: w_ready_when_space
Test w_ready_when_space passed
Starting test: aw_fifo_full
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_FIFO_FULL_BACKPRESSURE.sv:374: FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Test timeout
       Time: 100000000 Scope: tb_REQ_FIFO_FULL_BACKPRESSURE
