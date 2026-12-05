### Requirement Group `[REQ_WRITE_DOMAIN_CDC]`
Requirement: When clock crossing is enabled and the write reset is asserted, the write domain synchronization
registers (wr_gray_reg, rd_gray_meta, rd_gray_sync) must be cleared to zero. When clock crossing is enabled, the write domain synchronization registers must be updated
on the write clock: wr_gray_reg captures the current write Gray code, and the read Gray code
is passed through the two-stage synchronizer.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running write domain reset test...
  [CHECK] Write domain reset: PASS
Running read pointer crossing test...
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_DOMAIN_CDC.sv:138: FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_meta mismatch after reads
       Time: 86000 Scope: tb_REQ_WRITE_DOMAIN_CDC.check_read_pointer_crossing
