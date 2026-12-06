### Requirement Group `[REQ_READ_CONTROL]`
Requirement: When the read reset is asserted (active low), the read pointer must be cleared to zero.
This ensures the FIFO read side starts from a known state. The read pointer must be updated to the next read pointer value on the rising edge of the read clock.
The next read pointer is determined combinationally based on read enable and FIFO non-empty condition. The next read pointer defaults to the current read pointer when read enable is not asserted
or when the FIFO is empty. This prevents unintended read pointer advancement. When read enable is asserted and the FIFO is not empty, the next read pointer must be the current
read pointer incremented by one. This advances the read position for the next read operation. When early read is disabled, the memory read address must be driven by the current read pointer,
providing the address for the current read operation. When early read is disabled, the memory read enable must be driven directly by the read enable
signal, controlling when reads occur.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:69: warning: task definition for "apply_read_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:78: warning: task definition for "do_write" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:86: warning: task definition for "do_read" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:177: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:177: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:214: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:214: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:232: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:232: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:262: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:262: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:277: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:277: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:291: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:291: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:307: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:307: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:322: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:322: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:354: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:354: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:366: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:366: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:382: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:382: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:394: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:394: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:433: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:433: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:454: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:454: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:478: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:478: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:492: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_CONTROL.sv:492: error: Syntax error in task arguments.
