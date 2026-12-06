### Requirement Group `[REQ_SOURCE_READ]`
Requirement: The reg_src output is a mux of all registers r0-r15, selected by the one-hot inst_src_in signal. When reg_sr_clr is asserted, inst_src_in forces selection of r2 (bit 2), otherwise it mirrors inst_src. The r0 register always reflects the current pc value.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
=== REQ_SOURCE_READ: Starting tests ===
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_SOURCE_READ.sv:178: FAIL: [REQ_SOURCE_READ] read_r1: reg_src = 0x1110, expected = 0x1111
       Time: 410000 Scope: tb_REQ_SOURCE_READ.check_reg_src
