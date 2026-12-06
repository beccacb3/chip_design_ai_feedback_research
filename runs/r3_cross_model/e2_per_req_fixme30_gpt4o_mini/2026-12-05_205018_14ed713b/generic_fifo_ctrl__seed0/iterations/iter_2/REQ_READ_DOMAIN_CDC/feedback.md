### Requirement Group `[REQ_READ_DOMAIN_CDC]`
Requirement: When clock crossing is enabled and the read reset is asserted, the read domain synchronization
registers (rd_gray_reg, wr_gray_meta, wr_gray_sync) must be cleared to zero. When clock crossing is enabled, the read domain synchronization registers must be updated
on the read clock: rd_gray_reg captures the current read Gray code, and the write Gray code
is passed through the two-stage synchronizer.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_DOMAIN_CDC.sv:118: FAIL: [REQ_READ_DOMAIN_CDC] write pointer did not settle correctly
       Time: 130000 Scope: tb_REQ_READ_DOMAIN_CDC.test_write_pointer_settled
