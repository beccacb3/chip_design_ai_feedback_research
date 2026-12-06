### Requirement Group `[REQ_WRITE_STATUS]`
Requirement: The full status must be asserted when the write clock domain FIFO level equals the FIFO depth.
This prevents further writes when the FIFO is completely full. The almost full status must be asserted when the write clock domain FIFO level is greater than
or equal to the depth minus the almost full threshold. This provides an early warning of fullness.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_STATUS.sv:126: FAIL: [REQ_WRITE_STATUS] fifo_not_full: walmost_full = 1, expected 0 (level=7)
       Time: 520000 Scope: tb_REQ_WRITE_STATUS.check_write_status
