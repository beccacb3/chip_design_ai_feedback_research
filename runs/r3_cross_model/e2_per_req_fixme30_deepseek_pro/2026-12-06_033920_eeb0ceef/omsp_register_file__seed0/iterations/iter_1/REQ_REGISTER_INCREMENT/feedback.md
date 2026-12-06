### Requirement Group `[REQ_REGISTER_INCREMENT]`
Requirement: When reg_incr is asserted and a source register is selected via inst_src (or inst_src_in when reg_sr_clr is active), the selected register is incremented by 1 for byte operations or by 2 for word operations. The stack pointer r1 masks bit 0 to zero after increment.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_REGISTER_INCREMENT.sv:151: FAIL: [REQ_REGISTER_INCREMENT] byte_increment_r1: reg_src = 0x1234, expected 0x1236
       Time: 75000 Scope: tb_REQ_REGISTER_INCREMENT.check_increment
