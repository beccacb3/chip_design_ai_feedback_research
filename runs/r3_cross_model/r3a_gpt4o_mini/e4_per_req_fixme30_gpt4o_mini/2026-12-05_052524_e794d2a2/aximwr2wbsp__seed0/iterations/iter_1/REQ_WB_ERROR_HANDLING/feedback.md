### Requirement Group `[REQ_WB_ERROR_HANDLING]`
Requirement: If the Wishbone slave asserts err during a transaction, the module must
terminate the Wishbone cycle and strobe, set the error state, and
record the error in the error FIFO. The error state is cleared once
the error response has been propagated through the FIFO. The module
must not start a new Wishbone transaction while in the error state.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:108: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:105: warning: task definition for "test_wb_err_during_stb" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:141: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:138: warning: task definition for "test_wb_err_during_cycle" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:178: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:175: warning: task definition for "test_err_state_active" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:222: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:219: warning: task definition for "test_err_state_clear" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:197: error: Could not find variable ``i_wb_cyc'' in ``tb_REQ_WB_ERROR_HANDLING.test_err_state_active''
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:198: error: Could not find variable ``i_wb_stb'' in ``tb_REQ_WB_ERROR_HANDLING.test_err_state_active''
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:241: error: Could not find variable ``i_wb_cyc'' in ``tb_REQ_WB_ERROR_HANDLING.test_err_state_clear''
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:242: error: Could not find variable ``i_wb_stb'' in ``tb_REQ_WB_ERROR_HANDLING.test_err_state_clear''
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:160: error: Could not find variable ``i_wb_cyc'' in ``tb_REQ_WB_ERROR_HANDLING.test_wb_err_during_cycle''
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:161: error: Could not find variable ``i_wb_stb'' in ``tb_REQ_WB_ERROR_HANDLING.test_wb_err_during_cycle''
6 error(s) during elaboration.
