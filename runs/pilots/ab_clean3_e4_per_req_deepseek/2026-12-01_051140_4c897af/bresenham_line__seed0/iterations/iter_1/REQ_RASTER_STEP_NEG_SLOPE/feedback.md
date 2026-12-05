### Requirement Group `[REQ_RASTER_STEP_NEG_SLOPE]`
Requirement: In raster_state, when the minor slope is negative, the module must handle the
major coordinate direction based on the major axis. For y-major lines, the major
coordinate is decremented; for x-major lines, it is incremented. The minor
coordinate is decremented when the error condition is met, and the error term is
updated accordingly.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_RASTER_STEP_NEG_SLOPE tests
Test 1: neg_slope_y_major
FATAL: /work/runs/ab_clean3_e4_per_req_deepseek/2026-12-01_051140_4c897af/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_STEP_NEG_SLOPE.sv:119: FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major_first: major_o = 0, expected 10
       Time: 46000 Scope: tb_REQ_RASTER_STEP_NEG_SLOPE.check_output
