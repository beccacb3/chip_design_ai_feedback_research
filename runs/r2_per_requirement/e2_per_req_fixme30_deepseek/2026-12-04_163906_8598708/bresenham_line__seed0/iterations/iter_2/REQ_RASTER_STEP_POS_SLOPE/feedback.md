### Requirement Group `[REQ_RASTER_STEP_POS_SLOPE]`
Requirement: In raster_state, when the minor slope is positive and the major coordinate has not
reached its goal, the module must increment the major coordinate. If the doubled
error term plus delta_minor is at least delta_major, the minor coordinate must be
incremented and the error term adjusted; otherwise, only the error term is updated.
This applies for both x-major and y-major lines.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_RASTER_STEP_POS_SLOPE tests
Test 1: Line (0,0) to (5,3)
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_RASTER_STEP_POS_SLOPE.sv:99: FAIL: [REQ_RASTER_STEP_POS_SLOPE] valid_o not set after read_pixel_i
       Time: 76000 Scope: tb_REQ_RASTER_STEP_POS_SLOPE.read_next_pixel
