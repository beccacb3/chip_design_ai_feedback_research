### Requirement Group `[REQ_WRITE_STATUS]`
Requirement: The full status must be asserted when the write clock domain FIFO level equals the FIFO depth.
This prevents further writes when the FIFO is completely full. The almost full status must be asserted when the write clock domain FIFO level is greater than
or equal to the depth minus the almost full threshold. This provides an early warning of fullness.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_STATUS.sv:107: FAIL: [REQ_WRITE_STATUS] walmost_full mismatch: expected 0, got 1 at level 5
       Time: 132000 Scope: tb_REQ_WRITE_STATUS.check_almost_full_status
