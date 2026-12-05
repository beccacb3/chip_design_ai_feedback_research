### Requirement Group `[REQ_WRITE_DOMAIN_CDC]`
Requirement: When clock crossing is enabled and the write reset is asserted, the write domain synchronization
registers (wr_gray_reg, rd_gray_meta, rd_gray_sync) must be cleared to zero. When clock crossing is enabled, the write domain synchronization registers must be updated
on the write clock: wr_gray_reg captures the current write Gray code, and the read Gray code
is passed through the two-stage synchronizer.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/ab_clean3_e4_per_req_deepseek/2026-12-01_051140_4c897af/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_DOMAIN_CDC.sv:122: FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync mismatch. Expected x, got 3
       Time: 136000 Scope: tb_REQ_WRITE_DOMAIN_CDC.check_read_pointer_crossing
