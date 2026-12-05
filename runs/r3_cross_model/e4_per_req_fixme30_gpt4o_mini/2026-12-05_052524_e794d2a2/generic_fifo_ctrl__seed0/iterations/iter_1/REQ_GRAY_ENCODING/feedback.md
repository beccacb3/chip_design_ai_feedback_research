### Requirement Group `[REQ_GRAY_ENCODING]`
Requirement: The write pointer must be converted to Gray code for safe clock domain crossing.
The Gray code is computed as the XOR of the binary pointer with itself shifted right by one. The read pointer must be converted to Gray code for safe clock domain crossing.
The Gray code is computed as the XOR of the binary pointer with itself shifted right by one.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_GRAY_ENCODING.sv:71: warning: task definition for "test_gray_encoding" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_GRAY_ENCODING.sv:97: error: mem_waddr is not a valid l-value in tb_REQ_GRAY_ENCODING.check_gray_encoding.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_GRAY_ENCODING.sv:14:      : mem_waddr is declared here as wire.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_GRAY_ENCODING.sv:111: error: mem_raddr is not a valid l-value in tb_REQ_GRAY_ENCODING.check_gray_encoding.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_GRAY_ENCODING.sv:22:      : mem_raddr is declared here as wire.
2 error(s) during elaboration.
