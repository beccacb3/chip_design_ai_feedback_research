### Requirement Group `[REQ_RESET]`
Requirement: When the active-low reset is asserted, all internal state and output
control signals must be cleared to their reset values. This includes
FIFO pointers, length counters, filling flag, Wishbone cycle/strobe,
error state, and error FIFO. The reset behavior takes precedence over
any other concurrent operation.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:95: error: o_wb_cyc Unable to assign to unresolved wires.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:96: error: o_wb_stb Unable to assign to unresolved wires.
2 error(s) during elaboration.
