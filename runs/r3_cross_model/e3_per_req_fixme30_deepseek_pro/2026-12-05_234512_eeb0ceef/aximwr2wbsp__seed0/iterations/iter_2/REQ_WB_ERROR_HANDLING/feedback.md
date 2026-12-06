### Requirement Group `[REQ_WB_ERROR_HANDLING]`
Requirement: If the Wishbone slave asserts err during a transaction, the module must
terminate the Wishbone cycle and strobe, set the error state, and
record the error in the error FIFO. The error state is cleared once
the error response has been propagated through the FIFO. The module
must not start a new Wishbone transaction while in the error state.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test_wb_err_during_stb...
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:248: FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_stb: Expected SLVERR (2'b10), got 11
       Time: 225000 Scope: tb_REQ_WB_ERROR_HANDLING.test_wb_err_during_stb
