### Requirement Group `[REQ_AXI_AW_CHANNEL]`
Requirement: The module must accept AXI write address and control information when
awready and awvalid are both asserted. The address, ID, and burst
increment flag are captured into the address FIFO. The burst length is
loaded into the length counter, and the filling flag is set if the
burst length is non-zero. The address FIFO write pointer advances on
each accepted address. The address FIFO must not overflow.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_AXI_AW_CHANNEL.sv:97: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_AXI_AW_CHANNEL.sv:183: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_AXI_AW_CHANNEL.sv:200: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_AXI_AW_CHANNEL.sv:226: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_AXI_AW_CHANNEL.sv:249: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_AXI_AW_CHANNEL.sv:268: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_AXI_AW_CHANNEL.sv:359: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_AXI_AW_CHANNEL.sv:365: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_AXI_AW_CHANNEL.sv:440: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_AXI_AW_CHANNEL.sv:445: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_AXI_AW_CHANNEL.sv:464: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_AXI_AW_CHANNEL.sv:464: Syntax in assignment statement l-value.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_AXI_AW_CHANNEL.sv:472: sorry: break statements not supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_AXI_AW_CHANNEL.sv:500: sorry: overriding the default variable lifetime is not yet supported.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_AXI_AW_CHANNEL.sv:508: warning: Numeric constant truncated to 6 bits.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_AXI_AW_CHANNEL.sv:549: warning: Numeric constant truncated to 6 bits.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_AXI_AW_CHANNEL.sv:551: warning: Numeric constant truncated to 6 bits.
