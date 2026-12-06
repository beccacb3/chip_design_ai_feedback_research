### Requirement Group `[REQ_SOURCE_READ]`
Requirement: The reg_src output is a mux of all registers r0-r15, selected by the one-hot inst_src_in signal. When reg_sr_clr is asserted, inst_src_in forces selection of r2 (bit 2), otherwise it mirrors inst_src. The r0 register always reflects the current pc value.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_SOURCE_READ.sv:80: FAIL: [REQ_SOURCE_READ] read_r2: expected abcd, got 01cd
       Time: 56000 Scope: tb_REQ_SOURCE_READ.check_reg_src
