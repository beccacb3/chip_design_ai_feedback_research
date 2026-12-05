### Requirement Group `[REQ_RASTER_STEP_POS_SLOPE]`
Requirement: In raster_state, when the minor slope is positive and the major coordinate has not
reached its goal, the module must increment the major coordinate. If the doubled
error term plus delta_minor is at least delta_major, the minor coordinate must be
incremented and the error term adjusted; otherwise, only the error term is updated.
This applies for both x-major and y-major lines.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test 1: pos_slope_x_major
FATAL: /work/runs/ab_clean3_e4_per_req_deepseek/2026-12-01_051140_4c897af/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_STEP_POS_SLOPE.sv:421: FAIL: [REQ_RASTER_STEP_POS_SLOPE] Simulation timeout
       Time: 100000000 Scope: tb_REQ_RASTER_STEP_POS_SLOPE
