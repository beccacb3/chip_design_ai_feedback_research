### Requirement Group `[REQ_WRITE_DOMAIN_CDC]`
Requirement: When clock crossing is enabled and the write reset is asserted, the write domain synchronization
registers (wr_gray_reg, rd_gray_meta, rd_gray_sync) must be cleared to zero. When clock crossing is enabled, the write domain synchronization registers must be updated
on the write clock: wr_gray_reg captures the current write Gray code, and the read Gray code
is passed through the two-stage synchronizer.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting write_domain_reset scenario...
write_domain_reset scenario PASSED
Starting read_pointer_crossing scenario...
read_pointer_crossing scenario PASSED
Starting read_pointer_settled scenario...
read_pointer_settled scenario PASSED
Starting two-stage synchronizer verification...
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_DOMAIN_CDC.sv:340: FAIL: [REQ_WRITE_DOMAIN_CDC] First stage synchronizer (rd_gray_meta) not updated. Expected: 1, Got: 0
       Time: 970000 Scope: tb_REQ_WRITE_DOMAIN_CDC
