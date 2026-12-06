### Requirement Group `[REQ_ALU_EXECUTION]`
Requirement: The core executes arithmetic and logical operations on the fetched operands. Supported operations include add, add with carry, subtract, subtract with borrow, negate, rotate left/right with/without carry, swap, AND, OR, XOR, and multiply. The result is stored in rRESULT and the carry flag is computed for operations that affect it.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:76: warning: task definition for "test_alu_operations" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:101: error: Unable to bind wire/reg/memory `MXALU_ADD' in `tb_REQ_ALU_EXECUTION.alu_add'
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:269: error: Unable to bind wire/reg/memory `MXALU_ADD' in `tb_REQ_ALU_EXECUTION.alu_add_maximum_operands'
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:257: error: Unable to bind wire/reg/memory `MXALU_ADD' in `tb_REQ_ALU_EXECUTION.alu_add_zero_operands'
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:113: error: Unable to bind wire/reg/memory `MXALU_ADDC' in `tb_REQ_ALU_EXECUTION.alu_addc'
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:221: error: Unable to bind wire/reg/memory `MXALU_AND' in `tb_REQ_ALU_EXECUTION.alu_and'
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:233: error: Unable to bind wire/reg/memory `MXALU_IOR' in `tb_REQ_ALU_EXECUTION.alu_ior'
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:149: error: Unable to bind wire/reg/memory `MXALU_NEG' in `tb_REQ_ALU_EXECUTION.alu_neg'
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:161: error: Unable to bind wire/reg/memory `MXALU_RLC' in `tb_REQ_ALU_EXECUTION.alu_rlc'
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:197: error: Unable to bind wire/reg/memory `MXALU_RLNC' in `tb_REQ_ALU_EXECUTION.alu_rlnc'
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:173: error: Unable to bind wire/reg/memory `MXALU_RRC' in `tb_REQ_ALU_EXECUTION.alu_rrc'
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:185: error: Unable to bind wire/reg/memory `MXALU_RRNC' in `tb_REQ_ALU_EXECUTION.alu_rrnc'
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:125: error: Unable to bind wire/reg/memory `MXALU_SUB' in `tb_REQ_ALU_EXECUTION.alu_sub'
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:137: error: Unable to bind wire/reg/memory `MXALU_SUBC' in `tb_REQ_ALU_EXECUTION.alu_subc'
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:281: error: Unable to bind wire/reg/memory `MXALU_SUB' in `tb_REQ_ALU_EXECUTION.alu_subtract_equal_operands'
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:293: error: Unable to bind wire/reg/memory `MXALU_SUB' in `tb_REQ_ALU_EXECUTION.alu_subtract_smaller_target'
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:209: error: Unable to bind wire/reg/memory `MXALU_SWAP' in `tb_REQ_ALU_EXECUTION.alu_swap'
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_ALU_EXECUTION.sv:245: error: Unable to bind wire/reg/memory `MXALU_XOR' in `tb_REQ_ALU_EXECUTION.alu_xor'
17 error(s) during elaboration.
