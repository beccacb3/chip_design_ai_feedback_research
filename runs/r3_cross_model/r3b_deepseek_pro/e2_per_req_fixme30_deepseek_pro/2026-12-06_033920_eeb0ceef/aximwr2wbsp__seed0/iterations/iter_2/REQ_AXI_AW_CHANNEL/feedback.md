### Requirement Group `[REQ_AXI_AW_CHANNEL]`
Requirement: The module must accept AXI write address and control information when
awready and awvalid are both asserted. The address, ID, and burst
increment flag are captured into the address FIFO. The burst length is
loaded into the length counter, and the filling flag is set if the
burst length is non-zero. The address FIFO write pointer advances on
each accepted address. The address FIFO must not overflow.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_AXI_AW_CHANNEL.sv:111: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_AXI_AW_CHANNEL.sv:193: warning: task definition for "drain_one_wb_transaction" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_AXI_AW_CHANNEL.sv:221: sorry: break statements not supported.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_AXI_AW_CHANNEL.sv:207: warning: task definition for "drain_all_wb_transactions" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_AXI_AW_CHANNEL.sv:228: warning: task definition for "check_awready_low" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_AXI_AW_CHANNEL.sv:235: warning: task definition for "check_awready_high" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_AXI_AW_CHANNEL.sv:406: warning: Numeric constant truncated to 6 bits.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_AXI_AW_CHANNEL.sv:415: warning: Numeric constant truncated to 6 bits.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_AXI_AW_CHANNEL.sv:432: warning: Numeric constant truncated to 6 bits.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_AXI_AW_CHANNEL.sv:449: warning: Numeric constant truncated to 6 bits.
