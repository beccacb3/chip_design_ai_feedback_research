### Requirement Group `[REQ_SOURCE_READ]`
Requirement: The reg_src output is a mux of all registers r0-r15, selected by the one-hot inst_src_in signal. When reg_sr_clr is asserted, inst_src_in forces selection of r2 (bit 2), otherwise it mirrors inst_src. The r0 register always reflects the current pc value.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_SOURCE_READ.sv:82: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_SOURCE_READ.sv:106: warning: task definition for "init_inputs" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_SOURCE_READ.sv:169: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_SOURCE_READ.sv:169: error: malformed statement
