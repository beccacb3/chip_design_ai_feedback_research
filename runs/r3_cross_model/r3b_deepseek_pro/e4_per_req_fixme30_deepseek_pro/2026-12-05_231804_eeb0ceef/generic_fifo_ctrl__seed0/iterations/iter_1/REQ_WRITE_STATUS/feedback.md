### Requirement Group `[REQ_WRITE_STATUS]`
Requirement: The full status must be asserted when the write clock domain FIFO level equals the FIFO depth.
This prevents further writes when the FIFO is completely full. The almost full status must be asserted when the write clock domain FIFO level is greater than
or equal to the depth minus the almost full threshold. This provides an early warning of fullness.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
--- Testing fifo_full ---
--- Testing fifo_not_full ---
--- Testing almost_full_boundary ---
--- Testing below_almost_full ---
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_STATUS.sv:119: FAIL: [REQ_WRITE_STATUS] below_almost_full_after_read: walmost_full = 1, expected 0 (wcount=1)
       Time: 1146000 Scope: tb_REQ_WRITE_STATUS.check_write_status
