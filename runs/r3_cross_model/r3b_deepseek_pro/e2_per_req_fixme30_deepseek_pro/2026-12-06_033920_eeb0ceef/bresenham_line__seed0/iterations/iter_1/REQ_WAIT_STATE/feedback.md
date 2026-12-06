### Requirement Group `[REQ_WAIT_STATE]`
Requirement: In wait_state, the module must remain idle until draw_line_i is asserted. When
draw_line_i is asserted, the module must transition to line_prep_state, set busy_o
high, clear valid_o, and clear previously_outside_screen. It must also capture the
endpoint coordinates, reordering them so that the leftmost (or bottommost) point is
stored as the left pixel and the other as the right pixel, and compute the absolute
x and y differences and the minor slope direction.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_WAIT_STATE.sv:54: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_WAIT_STATE.sv:73: warning: task definition for "check_wait_state_idle" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_WAIT_STATE.sv:215: sorry: break statements not supported.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_WAIT_STATE.sv:218: sorry: break statements not supported.
