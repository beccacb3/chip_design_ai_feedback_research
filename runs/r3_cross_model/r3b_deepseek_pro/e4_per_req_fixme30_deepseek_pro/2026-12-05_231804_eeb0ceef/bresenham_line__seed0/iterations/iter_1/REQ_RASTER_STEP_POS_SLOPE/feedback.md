### Requirement Group `[REQ_RASTER_STEP_POS_SLOPE]`
Requirement: In raster_state, when the minor slope is positive and the major coordinate has not
reached its goal, the module must increment the major coordinate. If the doubled
error term plus delta_minor is at least delta_major, the minor coordinate must be
incremented and the error term adjusted; otherwise, only the error term is updated.
This applies for both x-major and y-major lines.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_STEP_POS_SLOPE.sv:77: warning: task definition for "reset_dut" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_STEP_POS_SLOPE.sv:110: warning: task definition for "read_next_pixel" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_STEP_POS_SLOPE.sv:129: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_STEP_POS_SLOPE.sv:133: error: Syntax error in task/function port declaration.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_STEP_POS_SLOPE.sv:134: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_STEP_POS_SLOPE.sv:137: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_STEP_POS_SLOPE.sv:138: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_STEP_POS_SLOPE.sv:169: warning: task definition for "test_pos_slope_x_major" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_STEP_POS_SLOPE.sv:213: warning: task definition for "test_pos_slope_y_major" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_STEP_POS_SLOPE.sv:250: warning: task definition for "test_pos_slope_inc_minor" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_STEP_POS_SLOPE.sv:282: warning: task definition for "test_pos_slope_no_inc_minor" has an empty port declaration list!
