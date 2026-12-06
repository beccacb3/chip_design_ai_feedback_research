### Requirement Group `[REQ_WRITE_STATUS]`
Requirement: The full status must be asserted when the write clock domain FIFO level equals the FIFO depth.
This prevents further writes when the FIFO is completely full. The almost full status must be asserted when the write clock domain FIFO level is greater than
or equal to the depth minus the almost full threshold. This provides an early warning of fullness.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_WRITE_STATUS tests...
Test: fifo_not_full
Test: fifo_full
Test: almost_full_boundary
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_STATUS.sv:187: FAIL: [REQ_WRITE_STATUS] Unexpected level at almost_full boundary: 7
       Time: 2595000 Scope: tb_REQ_WRITE_STATUS
