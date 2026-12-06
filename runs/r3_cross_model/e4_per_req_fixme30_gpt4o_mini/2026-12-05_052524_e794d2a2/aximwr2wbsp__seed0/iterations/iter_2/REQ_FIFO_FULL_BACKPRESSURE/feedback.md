### Requirement Group `[REQ_FIFO_FULL_BACKPRESSURE]`
Requirement: The module must assert awready and wready only when the corresponding
FIFO has space available. If either the address or data FIFO is full,
the module must not accept new address or data beats, preventing
overflow.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_FIFO_FULL_BACKPRESSURE.sv:136: FAIL: [REQ_FIFO_FULL_BACKPRESSURE] aw_fifo should be full, awready should not be asserted
       Time: 185000 Scope: tb_REQ_FIFO_FULL_BACKPRESSURE
