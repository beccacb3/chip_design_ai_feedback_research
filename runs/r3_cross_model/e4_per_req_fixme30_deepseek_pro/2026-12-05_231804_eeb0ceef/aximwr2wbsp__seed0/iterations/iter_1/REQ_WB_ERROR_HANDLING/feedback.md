### Requirement Group `[REQ_WB_ERROR_HANDLING]`
Requirement: If the Wishbone slave asserts err during a transaction, the module must
terminate the Wishbone cycle and strobe, set the error state, and
record the error in the error FIFO. The error state is cleared once
the error response has been propagated through the FIFO. The module
must not start a new Wishbone transaction while in the error state.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:102: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:166: warning: task definition for "wait_wb_start" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:171: warning: task definition for "complete_wb_normal" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:180: warning: task definition for "assert_wb_err" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:207: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:257: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:313: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:379: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:443: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_ERROR_HANDLING.sv:489: syntax error
