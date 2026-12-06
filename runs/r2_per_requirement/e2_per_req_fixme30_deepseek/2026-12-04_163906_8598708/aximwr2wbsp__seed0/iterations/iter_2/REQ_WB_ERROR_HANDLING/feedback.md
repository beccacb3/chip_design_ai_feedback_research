### Requirement Group `[REQ_WB_ERROR_HANDLING]`
Requirement: If the Wishbone slave asserts err during a transaction, the module must
terminate the Wishbone cycle and strobe, set the error state, and
record the error in the error FIFO. The error state is cleared once
the error response has been propagated through the FIFO. The module
must not start a new Wishbone transaction while in the error state.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:176: FAIL: [REQ_WB_ERROR_HANDLING] Expected SLVERR response (2'b11), got 00
       Time: 435000 Scope: tb_REQ_WB_ERROR_HANDLING.check_error_response
