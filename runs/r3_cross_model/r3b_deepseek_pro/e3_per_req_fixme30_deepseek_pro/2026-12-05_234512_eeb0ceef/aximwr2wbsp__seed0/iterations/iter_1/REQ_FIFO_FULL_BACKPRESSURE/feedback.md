### Requirement Group `[REQ_FIFO_FULL_BACKPRESSURE]`
Requirement: The module must assert awready and wready only when the corresponding
FIFO has space available. If either the address or data FIFO is full,
the module must not accept new address or data beats, preventing
overflow.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_FIFO_FULL_BACKPRESSURE.sv:179: sorry: break statements not supported.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_FIFO_FULL_BACKPRESSURE.sv:196: sorry: break statements not supported.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_FIFO_FULL_BACKPRESSURE.sv:354: sorry: break statements not supported.
