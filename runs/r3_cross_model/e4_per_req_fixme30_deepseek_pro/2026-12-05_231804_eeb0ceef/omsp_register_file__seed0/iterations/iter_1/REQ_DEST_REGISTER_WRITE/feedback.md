### Requirement Group `[REQ_DEST_REGISTER_WRITE]`
Requirement: When reg_dest_wr is asserted and a destination register is selected via inst_dest, the selected register is written with the modified destination value reg_dest_val_in. For byte operations (inst_bw=1), the upper 8 bits are zeroed; for word operations, the full 16-bit value is written. The stack pointer r1 additionally masks bit 0 to zero.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_DEST_REGISTER_WRITE.sv:161: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_DEST_REGISTER_WRITE.sv:37: error: reg reg_dest; cannot be driven by primitives or continuous assignment.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_DEST_REGISTER_WRITE.sv:37: error: Output port expression must support continuous assignment.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_DEST_REGISTER_WRITE.sv:37:      : Port 6 (reg_dest) of omsp_register_file is connected to reg_dest
2 error(s) during elaboration.
