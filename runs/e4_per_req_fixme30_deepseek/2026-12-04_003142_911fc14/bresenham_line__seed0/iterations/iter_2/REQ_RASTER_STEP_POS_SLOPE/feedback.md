### Requirement Group `[REQ_RASTER_STEP_POS_SLOPE]`
Requirement: In raster_state, when the minor slope is positive and the major coordinate has not
reached its goal, the module must increment the major coordinate. If the doubled
error term plus delta_minor is at least delta_major, the minor coordinate must be
incremented and the error term adjusted; otherwise, only the error term is updated.
This applies for both x-major and y-major lines.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_RASTER_STEP_POS_SLOPE.sv:149: FAIL: [REQ_RASTER_STEP_POS_SLOPE] x_major_o not set for x-major line
       Time: 26000 Scope: tb_REQ_RASTER_STEP_POS_SLOPE.check_pos_slope_x_major_inc_minor
