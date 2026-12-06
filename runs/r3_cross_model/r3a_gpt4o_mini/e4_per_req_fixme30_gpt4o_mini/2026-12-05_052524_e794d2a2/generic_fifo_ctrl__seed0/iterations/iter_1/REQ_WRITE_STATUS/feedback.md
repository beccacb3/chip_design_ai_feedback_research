### Requirement Group `[REQ_WRITE_STATUS]`
Requirement: The full status must be asserted when the write clock domain FIFO level equals the FIFO depth.
This prevents further writes when the FIFO is completely full. The almost full status must be asserted when the write clock domain FIFO level is greater than
or equal to the depth minus the almost full threshold. This provides an early warning of fullness.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_STATUS.sv:88: FAIL: [REQ_WRITE_STATUS] FIFO should be full.
       Time: 90000 Scope: tb_REQ_WRITE_STATUS.test_fifo_full
