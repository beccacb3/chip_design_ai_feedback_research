### Requirement Group `[REQ_REGISTER_INCREMENT]`
Requirement: When reg_incr is asserted and a source register is selected via inst_src (or inst_src_in when reg_sr_clr is active), the selected register is incremented by 1 for byte operations or by 2 for word operations. The stack pointer r1 masks bit 0 to zero after increment.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_REGISTER_INCREMENT.sv:153: FAIL: [REQ_REGISTER_INCREMENT] R1 byte increment mismatch: expected 00a6, got a5a6
       Time: 66000 Scope: tb_REQ_REGISTER_INCREMENT.test_increment
