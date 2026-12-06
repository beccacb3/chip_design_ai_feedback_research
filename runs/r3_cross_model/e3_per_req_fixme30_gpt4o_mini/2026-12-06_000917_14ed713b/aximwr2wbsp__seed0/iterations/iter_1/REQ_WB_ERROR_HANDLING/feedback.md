### Requirement Group `[REQ_WB_ERROR_HANDLING]`
Requirement: If the Wishbone slave asserts err during a transaction, the module must
terminate the Wishbone cycle and strobe, set the error state, and
record the error in the error FIFO. The error state is cleared once
the error response has been propagated through the FIFO. The module
must not start a new Wishbone transaction while in the error state.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:120: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:146: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:168: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:130: error: Could not find variable ``i_wb_cyc'' in ``tb_REQ_WB_ERROR_HANDLING''
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:131: error: Could not find variable ``i_wb_stb'' in ``tb_REQ_WB_ERROR_HANDLING''
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:156: error: Could not find variable ``i_wb_cyc'' in ``tb_REQ_WB_ERROR_HANDLING''
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:157: error: Could not find variable ``i_wb_stb'' in ``tb_REQ_WB_ERROR_HANDLING''
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:178: error: Could not find variable ``i_wb_cyc'' in ``tb_REQ_WB_ERROR_HANDLING''
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:179: error: Could not find variable ``i_wb_stb'' in ``tb_REQ_WB_ERROR_HANDLING''
6 error(s) during elaboration.
