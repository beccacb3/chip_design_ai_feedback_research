### Requirement Group `[REQ_RASTER_STEP_NEG_SLOPE]`
Requirement: In raster_state, when the minor slope is negative, the module must handle the
major coordinate direction based on the major axis. For y-major lines, the major
coordinate is decremented; for x-major lines, it is incremented. The minor
coordinate is decremented when the error condition is met, and the error term is
updated accordingly.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting test: neg_slope_y_major
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_RASTER_STEP_NEG_SLOPE.sv:116: FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major first pixel: major_o mismatch. Expected 10, got 0
       Time: 56000 Scope: tb_REQ_RASTER_STEP_NEG_SLOPE.check_pixel
