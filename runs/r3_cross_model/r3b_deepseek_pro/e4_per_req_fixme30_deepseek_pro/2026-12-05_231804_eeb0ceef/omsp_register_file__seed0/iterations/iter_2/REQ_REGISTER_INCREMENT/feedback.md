### Requirement Group `[REQ_REGISTER_INCREMENT]`
Requirement: When reg_incr is asserted and a source register is selected via inst_src (or inst_src_in when reg_sr_clr is active), the selected register is incremented by 1 for byte operations or by 2 for word operations. The stack pointer r1 masks bit 0 to zero after increment.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_REGISTER_INCREMENT.sv:258: FAIL: [REQ_REGISTER_INCREMENT] R2_word increment mismatch. Expected: 0036, Got: 0034
       Time: 1771000 Scope: tb_REQ_REGISTER_INCREMENT.check_increment
