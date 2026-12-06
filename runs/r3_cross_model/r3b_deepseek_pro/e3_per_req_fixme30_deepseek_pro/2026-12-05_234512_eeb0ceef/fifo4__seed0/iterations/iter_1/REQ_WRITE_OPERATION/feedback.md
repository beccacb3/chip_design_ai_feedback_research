### Requirement Group `[REQ_WRITE_OPERATION]`
Requirement: When the write enable (we) is asserted and the FIFO is not full, the data
on din must be written to the memory location pointed to by the write
pointer (wp). The write pointer must then be incremented (wrapping around
due to its 2-bit width) to point to the next write location. The write
pointer increment is calculated as wp_p1 = wp + 1.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:46: warning: task definition for "init_dut" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:127: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:130: error: Syntax error in task/function port declaration.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:131: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:135: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:138: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:138: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:155: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:155: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:143: warning: task definition for "verify_memory_content" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_WRITE_OPERATION.sv:180: warning: task definition for "do_clear" has an empty port declaration list!
