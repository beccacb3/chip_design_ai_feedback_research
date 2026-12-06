### Requirement Group `[REQ_FIFO_FULL_BACKPRESSURE]`
Requirement: The module must assert awready and wready only when the corresponding
FIFO has space available. If either the address or data FIFO is full,
the module must not accept new address or data beats, preventing
overflow.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_FIFO_FULL_BACKPRESSURE.sv:112: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_FIFO_FULL_BACKPRESSURE.sv:102: error: o_wb_cyc Unable to assign to unresolved wires.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_FIFO_FULL_BACKPRESSURE.sv:103: error: o_wb_stb Unable to assign to unresolved wires.
2 error(s) during elaboration.
