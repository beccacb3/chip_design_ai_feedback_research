### Requirement Group `[REQ_WAIT_STATE]`
Requirement: In wait_state, the module must remain idle until draw_line_i is asserted. When
draw_line_i is asserted, the module must transition to line_prep_state, set busy_o
high, clear valid_o, and clear previously_outside_screen. It must also capture the
endpoint coordinates, reordering them so that the leftmost (or bottommost) point is
stored as the left pixel and the other as the right pixel, and compute the absolute
x and y differences and the minor slope direction.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_WAIT_STATE.sv:64: warning: task definition for "test_draw_started" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_WAIT_STATE.sv:71: warning: task definition for "test_x_reversed" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_WAIT_STATE.sv:78: warning: task definition for "test_x_normal" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_WAIT_STATE.sv:85: warning: task definition for "test_y_reversed" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_WAIT_STATE.sv:92: warning: task definition for "test_y_normal" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_WAIT_STATE.sv:99: warning: task definition for "test_horizontal_line" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_WAIT_STATE.sv:106: warning: task definition for "test_vertical_line" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_WAIT_STATE.sv:113: warning: task definition for "test_single_point" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_WAIT_STATE.sv:68: error: Too many arguments (7, expecting 4) in call to task.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_WAIT_STATE.sv:103: error: Too many arguments (7, expecting 4) in call to task.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_WAIT_STATE.sv:117: error: Too many arguments (7, expecting 4) in call to task.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_WAIT_STATE.sv:110: error: Too many arguments (7, expecting 4) in call to task.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_WAIT_STATE.sv:82: error: Too many arguments (7, expecting 4) in call to task.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_WAIT_STATE.sv:75: error: Too many arguments (7, expecting 4) in call to task.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_WAIT_STATE.sv:96: error: Too many arguments (7, expecting 4) in call to task.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_WAIT_STATE.sv:89: error: Too many arguments (7, expecting 4) in call to task.
8 error(s) during elaboration.
