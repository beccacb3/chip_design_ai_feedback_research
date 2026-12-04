### Requirement Group `[REQ_WB_ERROR_HANDLING]`
Requirement: If the Wishbone slave asserts err during a transaction, the module must
terminate the Wishbone cycle and strobe, set the error state, and
record the error in the error FIFO. The error state is cleared once
the error response has been propagated through the FIFO. The module
must not start a new Wishbone transaction while in the error state.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting test: wb_err_during_stb
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:193: FAIL: [REQ_WB_ERROR_HANDLING] Expected error response (2'b10), got 11
       Time: 145000 Scope: tb_REQ_WB_ERROR_HANDLING.test_wb_err_during_stb
