### Requirement Group `[REQ_SOURCE_READ]`
Requirement: The reg_src output is a mux of all registers r0-r15, selected by the one-hot inst_src_in signal. When reg_sr_clr is asserted, inst_src_in forces selection of r2 (bit 2), otherwise it mirrors inst_src. The r0 register always reflects the current pc value.

### compile feedback
Compilation failed:
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_SOURCE_READ.sv:21: warning: Port 16 (pc) of omsp_register_file expects 16 bits, got 1.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_SOURCE_READ.sv:21:        : Padding 15 high bits of the port.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_SOURCE_READ.sv:133: error: pc is not a valid l-value in tb_REQ_SOURCE_READ.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_SOURCE_READ.sv:37:      : pc is declared here as wire.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_SOURCE_READ.sv:187: error: pc is not a valid l-value in tb_REQ_SOURCE_READ.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_SOURCE_READ.sv:37:      : pc is declared here as wire.
2 error(s) during elaboration.
