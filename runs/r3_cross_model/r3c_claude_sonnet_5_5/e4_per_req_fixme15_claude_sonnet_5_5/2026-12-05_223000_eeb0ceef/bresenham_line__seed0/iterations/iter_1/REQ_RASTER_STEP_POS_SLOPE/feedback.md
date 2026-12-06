### Requirement Group `[REQ_RASTER_STEP_POS_SLOPE]`
Requirement: In raster_state, when the minor slope is positive and the major coordinate has not
reached its goal, the module must increment the major coordinate. If the doubled
error term plus delta_minor is at least delta_major, the minor coordinate must be
incremented and the error term adjusted; otherwise, only the error term is updated.
This applies for both x-major and y-major lines.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme15_claude_sonnet_5_5/2026-12-05_223000_eeb0ceef/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_STEP_POS_SLOPE.sv:48: FAIL: [REQ_RASTER_STEP_POS_SLOPE] pixel 4 got (4,2) exp (4,1) line (0,0)-(10,4)
       Time: 126000 Scope: tb_REQ_RASTER_STEP_POS_SLOPE.run
