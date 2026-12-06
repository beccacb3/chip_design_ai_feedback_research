### Requirement Group `[REQ_FSR_OPERATIONS]`
Requirement: The core supports indirect addressing through FSR0, FSR1, and FSR2. The FSRs can be pre-incremented, post-incremented, post-decremented, or used with an offset from the W register. The FSRs can also be loaded via the LFSR instruction or written directly through their SFR addresses.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_FSR_OPERATIONS.sv:88: warning: task definition for "test_fsr_operations" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_FSR_OPERATIONS.sv:95: error: Unable to bind wire/reg/memory `MXFSR_POSTINC0' in `tb_REQ_FSR_OPERATIONS.test_fsr_operations'
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_FSR_OPERATIONS.sv:106: error: Unable to bind wire/reg/memory `MXFSR_POSTINC1' in `tb_REQ_FSR_OPERATIONS.test_fsr_operations'
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_FSR_OPERATIONS.sv:117: error: Unable to bind wire/reg/memory `MXFSR_POSTINC2' in `tb_REQ_FSR_OPERATIONS.test_fsr_operations'
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_FSR_OPERATIONS.sv:128: error: Unable to bind wire/reg/memory `MXFSR_POSTDEC0' in `tb_REQ_FSR_OPERATIONS.test_fsr_operations'
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_FSR_OPERATIONS.sv:139: error: Unable to bind wire/reg/memory `MXFSR_POSTDEC1' in `tb_REQ_FSR_OPERATIONS.test_fsr_operations'
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_FSR_OPERATIONS.sv:150: error: Unable to bind wire/reg/memory `MXFSR_POSTDEC2' in `tb_REQ_FSR_OPERATIONS.test_fsr_operations'
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_FSR_OPERATIONS.sv:161: error: Unable to bind wire/reg/memory `MXFSR_PREINC0' in `tb_REQ_FSR_OPERATIONS.test_fsr_operations'
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_FSR_OPERATIONS.sv:172: error: Unable to bind wire/reg/memory `MXFSR_PREINC1' in `tb_REQ_FSR_OPERATIONS.test_fsr_operations'
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_FSR_OPERATIONS.sv:183: error: Unable to bind wire/reg/memory `MXFSR_PREINC2' in `tb_REQ_FSR_OPERATIONS.test_fsr_operations'
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_FSR_OPERATIONS.sv:194: error: Unable to bind wire/reg/memory `MXALU_LFSR' in `tb_REQ_FSR_OPERATIONS.test_fsr_operations'
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_FSR_OPERATIONS.sv:205: error: Unable to bind wire/reg/memory `MXALU_LFSR' in `tb_REQ_FSR_OPERATIONS.test_fsr_operations'
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_FSR_OPERATIONS.sv:216: error: Unable to bind wire/reg/memory `MXALU_LFSR' in `tb_REQ_FSR_OPERATIONS.test_fsr_operations'
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_FSR_OPERATIONS.sv:227: error: Unable to bind wire/reg/memory `MXBSR_BSR' in `tb_REQ_FSR_OPERATIONS.test_fsr_operations'
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_FSR_OPERATIONS.sv:238: error: Unable to bind wire/reg/memory `MXBSR_BSA' in `tb_REQ_FSR_OPERATIONS.test_fsr_operations'
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_FSR_OPERATIONS.sv:249: error: Unable to bind wire/reg/memory `MXBSR_BSR' in `tb_REQ_FSR_OPERATIONS.test_fsr_operations'
15 error(s) during elaboration.
