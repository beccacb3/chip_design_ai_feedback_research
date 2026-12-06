### Requirement Group `[REQ_RASTER_STEP_POS_SLOPE]`
Requirement: In raster_state, when the minor slope is positive and the major coordinate has not
reached its goal, the module must increment the major coordinate. If the doubled
error term plus delta_minor is at least delta_major, the minor coordinate must be
incremented and the error term adjusted; otherwise, only the error term is updated.
This applies for both x-major and y-major lines.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_STEP_POS_SLOPE.sv:81: FAIL: [REQ_RASTER_STEP_POS_SLOPE] Expected (5,3) but got (0,0)
       Time: 40000 Scope: tb_REQ_RASTER_STEP_POS_SLOPE.test_pos_slope_x_major
