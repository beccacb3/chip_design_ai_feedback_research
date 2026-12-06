### Requirement Group `[REQ_READ_DOMAIN_CDC]`
Requirement: When clock crossing is enabled and the read reset is asserted, the read domain synchronization
registers (rd_gray_reg, wr_gray_meta, wr_gray_sync) must be cleared to zero. When clock crossing is enabled, the read domain synchronization registers must be updated
on the read clock: rd_gray_reg captures the current read Gray code, and the write Gray code
is passed through the two-stage synchronizer.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_DOMAIN_CDC.sv:71: FAIL: [REQ_READ_DOMAIN_CDC] Simulation timed out after 10000 write clock cycles
       Time: 100015000 Scope: tb_REQ_READ_DOMAIN_CDC
