### Requirement Group `[REQ_READ_STATUS]`
Requirement: The empty status must be asserted when the read clock domain FIFO level equals zero.
This prevents further reads when the FIFO is completely empty. The almost empty status must be asserted when the read clock domain FIFO level is less than
or equal to the almost empty threshold. This provides an early warning of emptiness.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/ab_clean3_e4_per_req_deepseek/2026-12-01_051140_4c897af/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_STATUS.sv:130: FAIL: [REQ_READ_STATUS] fifo_not_empty: ralmost_empty = 1, expected 0
       Time: 359000 Scope: tb_REQ_READ_STATUS.check_almost_empty
