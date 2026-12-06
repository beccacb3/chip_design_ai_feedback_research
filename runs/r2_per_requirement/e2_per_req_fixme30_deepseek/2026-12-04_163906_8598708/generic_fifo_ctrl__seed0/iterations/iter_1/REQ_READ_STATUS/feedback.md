### Requirement Group `[REQ_READ_STATUS]`
Requirement: The empty status must be asserted when the read clock domain FIFO level equals zero.
This prevents further reads when the FIFO is completely empty. The almost empty status must be asserted when the read clock domain FIFO level is less than
or equal to the almost empty threshold. This provides an early warning of emptiness.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_STATUS.sv:112: FAIL: [REQ_READ_STATUS] rite: expected rempty=0, got 1
       Time: 37000 Scope: tb_REQ_READ_STATUS.check_empty
