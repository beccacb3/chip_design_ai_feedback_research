### Requirement Group `[REQ_AXI_W_CHANNEL]`
Requirement: The module must accept AXI write data when wready and wvalid are both
asserted. The write data and strobes are captured into the data FIFO,
and the data FIFO write pointer advances on each accepted beat. The
data FIFO must not overflow.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_AXI_W_CHANNEL.sv:100: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_AXI_W_CHANNEL.sv:146: sorry: break statements not supported.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_AXI_W_CHANNEL.sv:157: warning: task definition for "wait_wready" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_AXI_W_CHANNEL.sv:171: warning: task definition for "drain_wb_beat" has an empty port declaration list!
