### Requirement Group `[REQ_RASTER_STEP_NEG_SLOPE]`
Requirement: In raster_state, when the minor slope is negative, the module must handle the
major coordinate direction based on the major axis. For y-major lines, the major
coordinate is decremented; for x-major lines, it is incremented. The minor
coordinate is decremented when the error condition is met, and the error term is
updated accordingly.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_STEP_NEG_SLOPE.sv:81: FAIL: [REQ_RASTER_STEP_NEG_SLOPE] Initial pixel coordinates incorrect.
       Time: 35000 Scope: tb_REQ_RASTER_STEP_NEG_SLOPE.test_neg_slope_y_major
