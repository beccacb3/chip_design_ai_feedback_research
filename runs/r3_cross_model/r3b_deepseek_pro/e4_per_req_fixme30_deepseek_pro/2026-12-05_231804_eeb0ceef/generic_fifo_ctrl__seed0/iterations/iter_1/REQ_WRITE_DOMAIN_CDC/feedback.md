### Requirement Group `[REQ_WRITE_DOMAIN_CDC]`
Requirement: When clock crossing is enabled and the write reset is asserted, the write domain synchronization
registers (wr_gray_reg, rd_gray_meta, rd_gray_sync) must be cleared to zero. When clock crossing is enabled, the write domain synchronization registers must be updated
on the write clock: wr_gray_reg captures the current write Gray code, and the read Gray code
is passed through the two-stage synchronizer.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_DOMAIN_CDC.sv:80: warning: task definition for "apply_write_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_DOMAIN_CDC.sv:90: warning: task definition for "apply_read_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_DOMAIN_CDC.sv:100: warning: task definition for "do_write" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_DOMAIN_CDC.sv:108: warning: task definition for "do_read" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_DOMAIN_CDC.sv:213: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_DOMAIN_CDC.sv:213: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_DOMAIN_CDC.sv:214: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_DOMAIN_CDC.sv:214: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_DOMAIN_CDC.sv:229: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_DOMAIN_CDC.sv:229: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_DOMAIN_CDC.sv:273: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_DOMAIN_CDC.sv:273: error: malformed statement
