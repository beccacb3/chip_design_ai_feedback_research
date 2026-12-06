### Requirement Group `[REQ_RESET]`
Requirement: When rst_i is asserted, the module must reset all internal state and outputs to their
default values. This includes clearing the FSM state to wait_state, clearing all
line-drawing registers, and deasserting busy_o, valid_o, and x_major_o.


### compile feedback
Compilation failed:
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:57: warning: task definition for "test_reset_active_idle" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:79: warning: task definition for "test_reset_active_during_draw" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:126: sorry: break statements not supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:110: warning: task definition for "test_reset_active_after_draw" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:141: warning: task definition for "test_reset_release" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:180: warning: task definition for "test_reset_clears_fsm" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:209: warning: task definition for "test_reset_with_read_pixel" has an empty port declaration list!
