### Requirement Group `[REQ_SOURCE_READ]`
Requirement: The reg_src output is a mux of all registers r0-r15, selected by the one-hot inst_src_in signal. When reg_sr_clr is asserted, inst_src_in forces selection of r2 (bit 2), otherwise it mirrors inst_src. The r0 register always reflects the current pc value.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_SOURCE_READ.sv:110: FAIL: [REQ_SOURCE_READ] read_r1: reg_src mismatch for r1: expected 1001, got 1000
       Time: 376000 Scope: tb_REQ_SOURCE_READ.check_reg_src
