### Requirement Group `[REQ_WB_ERROR_HANDLING]`
Requirement: If the Wishbone slave asserts err during a transaction, the module must
terminate the Wishbone cycle and strobe, set the error state, and
record the error in the error FIFO. The error state is cleared once
the error response has been propagated through the FIFO. The module
must not start a new Wishbone transaction while in the error state.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:174: FAIL: [REQ_WB_ERROR_HANDLING] o_wb_cyc not deasserted after error
       Time: 105000 Scope: tb_REQ_WB_ERROR_HANDLING.wb_err_during_stb
