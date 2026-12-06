### Requirement Group `[REQ_RASTER_STEP_POS_SLOPE]`
Requirement: In raster_state, when the minor slope is positive and the major coordinate has not
reached its goal, the module must increment the major coordinate. If the doubled
error term plus delta_minor is at least delta_major, the minor coordinate must be
incremented and the error term adjusted; otherwise, only the error term is updated.
This applies for both x-major and y-major lines.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test: pos_slope_x_major
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_RASTER_STEP_POS_SLOPE.sv:104: FAIL: [REQ_RASTER_STEP_POS_SLOPE] pos_slope_x_major: minor_o mismatch. Expected 0, got 1
       Time: 95000 Scope: tb_REQ_RASTER_STEP_POS_SLOPE.read_and_check
