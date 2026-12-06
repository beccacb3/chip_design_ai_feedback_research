### Requirement Group `[REQ_RASTER_STEP_NEG_SLOPE]`
Requirement: In raster_state, when the minor slope is negative, the module must handle the
major coordinate direction based on the major axis. For y-major lines, the major
coordinate is decremented; for x-major lines, it is incremented. The minor
coordinate is decremented when the error condition is met, and the error term is
updated accordingly.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_RASTER_STEP_NEG_SLOPE tests
Starting test 1: neg_slope_y_major
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_RASTER_STEP_NEG_SLOPE.sv:112: FAIL: [REQ_RASTER_STEP_NEG_SLOPE] valid_o mismatch: expected 1, got 0
       Time: 96000 Scope: tb_REQ_RASTER_STEP_NEG_SLOPE.check_output
