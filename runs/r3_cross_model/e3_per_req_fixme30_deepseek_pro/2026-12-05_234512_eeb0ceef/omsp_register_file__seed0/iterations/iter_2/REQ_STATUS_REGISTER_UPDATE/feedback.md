### Requirement Group `[REQ_STATUS_REGISTER_UPDATE]`
Requirement: The status register r2 is updated on each clock edge. When reg_sr_clr is asserted, r2 is cleared to zero. Otherwise, the status flags (carry, zero, negative, overflow) are updated from alu_stat when the corresponding alu_stat_wr bits are set, or from the destination value when r2_wr is asserted, or retain their previous values. The upper bits [7:3] are updated from the destination value when r2_wr is asserted, otherwise retained.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_STATUS_REGISTER_UPDATE.sv:66: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_STATUS_REGISTER_UPDATE.sv:74: warning: task definition for "init_inputs" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_STATUS_REGISTER_UPDATE.sv:274: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_STATUS_REGISTER_UPDATE.sv:274: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_STATUS_REGISTER_UPDATE.sv:294: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_STATUS_REGISTER_UPDATE.sv:294: error: malformed statement
