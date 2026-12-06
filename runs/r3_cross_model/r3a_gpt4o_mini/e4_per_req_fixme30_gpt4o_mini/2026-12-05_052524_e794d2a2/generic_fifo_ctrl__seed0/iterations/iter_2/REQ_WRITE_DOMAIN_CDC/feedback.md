### Requirement Group `[REQ_WRITE_DOMAIN_CDC]`
Requirement: When clock crossing is enabled and the write reset is asserted, the write domain synchronization
registers (wr_gray_reg, rd_gray_meta, rd_gray_sync) must be cleared to zero. When clock crossing is enabled, the write domain synchronization registers must be updated
on the write clock: wr_gray_reg captures the current write Gray code, and the read Gray code
is passed through the two-stage synchronizer.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_DOMAIN_CDC.sv:100: FAIL: [REQ_WRITE_DOMAIN_CDC] read pointer not updated after synchronization
       Time: 150000 Scope: tb_REQ_WRITE_DOMAIN_CDC
