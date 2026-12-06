### Requirement Group `[REQ_OPERAND_FETCH]`
Requirement: The core fetches operands for instruction execution. Operands can come from the working register, file registers (via data memory), immediate values, or bit masks. The effective address for file register access is computed based on the bank select register, sign extension, or literal address. The data memory bus is driven with the appropriate address and strobe for file register reads.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:108: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:122: warning: task definition for "handle_iwb" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:132: warning: task definition for "handle_dwb" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:161: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:166: error: Syntax error in task/function port declaration.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:167: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:169: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:170: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:184: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:204: error: Syntax error in task/function port declaration.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:255: warning: task definition for "test_operand_from_file" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:284: warning: task definition for "test_operand_from_literal" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:317: warning: task definition for "test_operand_from_mask" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:354: warning: task definition for "test_target_from_file" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:381: warning: task definition for "test_target_from_literal" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:408: warning: task definition for "test_target_from_wreg" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:443: warning: task definition for "test_effective_addr_bsr" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:480: warning: task definition for "test_effective_addr_bsa" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:512: warning: task definition for "test_effective_addr_lit" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:539: warning: task definition for "test_indirect_fsr0" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:582: warning: task definition for "test_indirect_fsr1" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:621: warning: task definition for "test_indirect_fsr2" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:660: warning: task definition for "test_preinc_fsr0" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:713: warning: task definition for "test_postinc_fsr1" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_FETCH.sv:765: warning: task definition for "test_postdec_fsr2" has an empty port declaration list!
