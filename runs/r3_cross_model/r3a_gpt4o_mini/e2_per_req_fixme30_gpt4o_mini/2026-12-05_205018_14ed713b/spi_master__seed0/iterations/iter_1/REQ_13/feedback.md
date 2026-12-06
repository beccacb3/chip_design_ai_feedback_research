### Requirement Group `[REQ_13]`
Requirement: The character received output is the XOR of the two character received flags, indicating a pending received character.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_13.sv:72: warning: task definition for "test_char_pending" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_13.sv:106: warning: task definition for "test_no_char_pending" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_13.sv:30: error: reg data; cannot be driven by primitives or continuous assignment.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_13.sv:30: error: Inout port expression must support continuous assignment.
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_13.sv:30:      : Port 3 (data) of spi_master is connected to data
2 error(s) during elaboration.
