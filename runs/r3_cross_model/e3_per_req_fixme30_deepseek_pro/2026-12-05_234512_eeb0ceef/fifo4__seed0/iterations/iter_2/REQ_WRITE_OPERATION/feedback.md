### Requirement Group `[REQ_WRITE_OPERATION]`
Requirement: When the write enable (we) is asserted and the FIFO is not full, the data
on din must be written to the memory location pointed to by the write
pointer (wp). The write pointer must then be incremented (wrapping around
due to its 2-bit width) to point to the next write location. The write
pointer increment is calculated as wp_p1 = wp + 1.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:45: warning: task definition for "init_dut" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:103: warning: task definition for "do_read" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:126: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:129: error: Syntax error in task/function port declaration.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:130: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:134: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:137: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:137: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:142: warning: task definition for "verify_memory_content" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_OPERATION.sv:183: warning: task definition for "do_clear" has an empty port declaration list!
