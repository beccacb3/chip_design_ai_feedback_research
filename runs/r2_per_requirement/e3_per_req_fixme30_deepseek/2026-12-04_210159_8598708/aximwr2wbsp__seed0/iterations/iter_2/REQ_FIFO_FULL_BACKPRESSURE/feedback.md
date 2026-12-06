### Requirement Group `[REQ_FIFO_FULL_BACKPRESSURE]`
Requirement: The module must assert awready and wready only when the corresponding
FIFO has space available. If either the address or data FIFO is full,
the module must not accept new address or data beats, preventing
overflow.


### compile feedback
Compilation failed:
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_FIFO_FULL_BACKPRESSURE.sv:293: sorry: break statements not supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_FIFO_FULL_BACKPRESSURE.sv:366: sorry: break statements not supported.
