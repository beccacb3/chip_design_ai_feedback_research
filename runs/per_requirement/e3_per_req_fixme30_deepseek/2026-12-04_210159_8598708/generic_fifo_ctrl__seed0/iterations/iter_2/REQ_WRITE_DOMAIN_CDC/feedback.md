### Requirement Group `[REQ_WRITE_DOMAIN_CDC]`
Requirement: When clock crossing is enabled and the write reset is asserted, the write domain synchronization
registers (wr_gray_reg, rd_gray_meta, rd_gray_sync) must be cleared to zero. When clock crossing is enabled, the write domain synchronization registers must be updated
on the write clock: wr_gray_reg captures the current write Gray code, and the read Gray code
is passed through the two-stage synchronizer.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_DOMAIN_CDC.sv:73: FAIL: [REQ_WRITE_DOMAIN_CDC] read_pointer_crossing - rd_gray_meta mismatch. Expected 2, got 0
       Time: 286000 Scope: tb_REQ_WRITE_DOMAIN_CDC.check_write_domain_regs
