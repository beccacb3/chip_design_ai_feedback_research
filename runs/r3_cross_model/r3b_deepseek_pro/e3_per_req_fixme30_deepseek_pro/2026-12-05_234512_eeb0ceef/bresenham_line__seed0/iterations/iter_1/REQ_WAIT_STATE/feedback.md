### Requirement Group `[REQ_WAIT_STATE]`
Requirement: In wait_state, the module must remain idle until draw_line_i is asserted. When
draw_line_i is asserted, the module must transition to line_prep_state, set busy_o
high, clear valid_o, and clear previously_outside_screen. It must also capture the
endpoint coordinates, reordering them so that the leftmost (or bottommost) point is
stored as the left pixel and the other as the right pixel, and compute the absolute
x and y differences and the minor slope direction.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_WAIT_STATE.sv:108: syntax error
