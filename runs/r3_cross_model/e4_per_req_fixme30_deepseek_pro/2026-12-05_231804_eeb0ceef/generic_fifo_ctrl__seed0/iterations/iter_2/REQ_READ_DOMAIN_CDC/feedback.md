### Requirement Group `[REQ_READ_DOMAIN_CDC]`
Requirement: When clock crossing is enabled and the read reset is asserted, the read domain synchronization
registers (rd_gray_reg, wr_gray_meta, wr_gray_sync) must be cleared to zero. When clock crossing is enabled, the read domain synchronization registers must be updated
on the read clock: rd_gray_reg captures the current read Gray code, and the write Gray code
is passed through the two-stage synchronizer.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_DOMAIN_CDC.sv:62: warning: task definition for "init" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_DOMAIN_CDC.sv:77: warning: task definition for "reset_write_domain" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_DOMAIN_CDC.sv:89: warning: task definition for "reset_read_domain" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_DOMAIN_CDC.sv:101: warning: task definition for "do_write" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_DOMAIN_CDC.sv:111: warning: task definition for "do_read" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_DOMAIN_CDC.sv:134: warning: task definition for "wait_write_sync" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_DOMAIN_CDC.sv:314: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_DOMAIN_CDC.sv:314: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_DOMAIN_CDC.sv:315: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_DOMAIN_CDC.sv:315: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_DOMAIN_CDC.sv:316: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_DOMAIN_CDC.sv:316: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_DOMAIN_CDC.sv:422: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_DOMAIN_CDC.sv:422: error: malformed statement
