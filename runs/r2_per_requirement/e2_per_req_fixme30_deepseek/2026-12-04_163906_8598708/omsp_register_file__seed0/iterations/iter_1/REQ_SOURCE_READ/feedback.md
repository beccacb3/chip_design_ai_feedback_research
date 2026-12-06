### Requirement Group `[REQ_SOURCE_READ]`
Requirement: The reg_src output is a mux of all registers r0-r15, selected by the one-hot inst_src_in signal. When reg_sr_clr is asserted, inst_src_in forces selection of r2 (bit 2), otherwise it mirrors inst_src. The r0 register always reflects the current pc value.

### compile feedback
Compilation failed:
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_SOURCE_READ.sv:55: warning: task definition for "initialize" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_SOURCE_READ.sv:77: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_SOURCE_READ.sv:70: error: pc is not a valid l-value in tb_REQ_SOURCE_READ.initialize.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_SOURCE_READ.sv:33:      : pc is declared here as wire.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_SOURCE_READ.sv:17: warning: Port 16 (pc) of omsp_register_file expects 16 bits, got 1.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_SOURCE_READ.sv:17:        : Padding 15 high bits of the port.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_SOURCE_READ.sv:143: error: pc is not a valid l-value in tb_REQ_SOURCE_READ.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_SOURCE_READ.sv:33:      : pc is declared here as wire.
2 error(s) during elaboration.
