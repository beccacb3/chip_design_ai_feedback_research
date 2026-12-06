### Requirement Group `[REQ_REGISTER_INCREMENT]`
Requirement: When reg_incr is asserted and a source register is selected via inst_src (or inst_src_in when reg_sr_clr is active), the selected register is incremented by 1 for byte operations or by 2 for word operations. The stack pointer r1 masks bit 0 to zero after increment.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_REGISTER_INCREMENT.sv:213: FAIL: [REQ_REGISTER_INCREMENT] byte_increment_r1: write verification failed. Expected 12ff, got 12fe
       Time: 88000 Scope: tb_REQ_REGISTER_INCREMENT.test_increment
