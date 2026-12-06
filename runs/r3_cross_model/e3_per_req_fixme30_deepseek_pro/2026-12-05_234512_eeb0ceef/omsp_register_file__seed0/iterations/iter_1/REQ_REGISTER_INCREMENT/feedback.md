### Requirement Group `[REQ_REGISTER_INCREMENT]`
Requirement: When reg_incr is asserted and a source register is selected via inst_src (or inst_src_in when reg_sr_clr is active), the selected register is incremented by 1 for byte operations or by 2 for word operations. The stack pointer r1 masks bit 0 to zero after increment.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_REGISTER_INCREMENT.sv:87: warning: task definition for "init_inputs" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_REGISTER_INCREMENT.sv:105: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_REGISTER_INCREMENT.sv:155: sorry: Reference ports not supported yet.
1 error(s) during elaboration.
