### Requirement Group `[REQ_READ_STATUS]`
Requirement: The empty status must be asserted when the read clock domain FIFO level equals zero.
This prevents further reads when the FIFO is completely empty. The almost empty status must be asserted when the read clock domain FIFO level is less than
or equal to the almost empty threshold. This provides an early warning of emptiness.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_STATUS.sv:90: FAIL: [REQ_READ_STATUS] FIFO should not be almost empty.
       Time: 20000 Scope: tb_REQ_READ_STATUS.test_fifo_empty
