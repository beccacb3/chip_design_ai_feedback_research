### Requirement Group `[REQ_GRAY_BIT_MANAGEMENT]`
Requirement: The gray bit (gb) is used to distinguish between full and empty states
when the write and read pointers are equal. It must be cleared to 0 on a
read operation (which can make the FIFO empty). The gray bit is also
cleared on reset and clear operations.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_GRAY_BIT_MANAGEMENT.sv:34: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_GRAY_BIT_MANAGEMENT.sv:46: warning: task definition for "apply_clear" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_GRAY_BIT_MANAGEMENT.sv:63: warning: task definition for "read_word" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_GRAY_BIT_MANAGEMENT.sv:70: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_GRAY_BIT_MANAGEMENT.sv:72: error: Syntax error in task/function port declaration.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_GRAY_BIT_MANAGEMENT.sv:73: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_GRAY_BIT_MANAGEMENT.sv:75: error: malformed statement
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_GRAY_BIT_MANAGEMENT.sv:76: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/fifo4__seed0/iterations/iter_0/req_tbs/tb_REQ_GRAY_BIT_MANAGEMENT.sv:84: syntax error
I give up.
