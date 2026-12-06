### Requirement Group `[REQ_STATUS_OUTPUTS]`
Requirement: The status register r2 drives the status output (bits 8, 2, 1, 0 for V, N, Z, C), the gie output (bit 3), the cpuoff output (bit 4 or combinational next value when r2_wr is active), the oscoff output (bit 5), and the scg1 output (bit 7).

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_STATUS_OUTPUTS.sv:93: warning: task definition for "test_status_flags_output" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_STATUS_OUTPUTS.sv:106: warning: task definition for "test_gie_output_set" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_STATUS_OUTPUTS.sv:119: warning: task definition for "test_cpuoff_output_set" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_STATUS_OUTPUTS.sv:139: warning: task definition for "test_oscoff_output_set" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_STATUS_OUTPUTS.sv:159: warning: task definition for "test_scg1_output_set" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_STATUS_OUTPUTS.sv:179: warning: task definition for "test_gie_output_clear" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_STATUS_OUTPUTS.sv:199: warning: task definition for "test_cpuoff_output_clear" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_STATUS_OUTPUTS.sv:219: warning: task definition for "test_oscoff_output_clear" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_STATUS_OUTPUTS.sv:239: warning: task definition for "test_scg1_output_clear" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_STATUS_OUTPUTS.sv:259: warning: task definition for "test_cpuoff_immediate_write" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_STATUS_OUTPUTS.sv:44: error: reg status; cannot be driven by primitives or continuous assignment.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_STATUS_OUTPUTS.sv:44: error: Output port expression must support continuous assignment.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_STATUS_OUTPUTS.sv:44:      : Port 9 (status) of omsp_register_file is connected to status
2 error(s) during elaboration.
