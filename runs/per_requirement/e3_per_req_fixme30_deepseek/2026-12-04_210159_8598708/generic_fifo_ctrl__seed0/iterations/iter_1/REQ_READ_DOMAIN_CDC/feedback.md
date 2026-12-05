### Requirement Group `[REQ_READ_DOMAIN_CDC]`
Requirement: When clock crossing is enabled and the read reset is asserted, the read domain synchronization
registers (rd_gray_reg, wr_gray_meta, wr_gray_sync) must be cleared to zero. When clock crossing is enabled, the read domain synchronization registers must be updated
on the read clock: rd_gray_reg captures the current read Gray code, and the write Gray code
is passed through the two-stage synchronizer.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Read domain reset check passed
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_DOMAIN_CDC.sv:116: FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_meta not updated after write
       Time: 96000 Scope: tb_REQ_READ_DOMAIN_CDC.check_write_pointer_crossing
