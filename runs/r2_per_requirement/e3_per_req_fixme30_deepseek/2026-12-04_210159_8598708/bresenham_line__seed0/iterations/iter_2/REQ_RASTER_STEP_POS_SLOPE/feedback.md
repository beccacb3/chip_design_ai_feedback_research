### Requirement Group `[REQ_RASTER_STEP_POS_SLOPE]`
Requirement: In raster_state, when the minor slope is positive and the major coordinate has not
reached its goal, the module must increment the major coordinate. If the doubled
error term plus delta_minor is at least delta_major, the minor coordinate must be
incremented and the error term adjusted; otherwise, only the error term is updated.
This applies for both x-major and y-major lines.


### compile feedback
Compilation failed:
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_RASTER_STEP_POS_SLOPE.sv:50: warning: task definition for "reset_dut" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_RASTER_STEP_POS_SLOPE.sv:83: warning: task definition for "wait_busy_high" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_RASTER_STEP_POS_SLOPE.sv:94: sorry: break statements not supported.
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_RASTER_STEP_POS_SLOPE.sv:89: warning: task definition for "wait_valid_pixel" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_RASTER_STEP_POS_SLOPE.sv:99: warning: task definition for "read_next_pixel" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_RASTER_STEP_POS_SLOPE.sv:121: warning: task definition for "test_pos_slope_x_major_inc" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_RASTER_STEP_POS_SLOPE.sv:184: warning: task definition for "test_pos_slope_y_major" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_RASTER_STEP_POS_SLOPE.sv:247: warning: task definition for "test_pos_slope_inc_minor" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_RASTER_STEP_POS_SLOPE.sv:303: warning: task definition for "test_pos_slope_no_inc_minor" has an empty port declaration list!
