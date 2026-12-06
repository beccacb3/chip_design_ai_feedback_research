### Requirement Group `[REQ_RASTER_STEP_NEG_SLOPE]`
Requirement: In raster_state, when the minor slope is negative, the module must handle the
major coordinate direction based on the major axis. For y-major lines, the major
coordinate is decremented; for x-major lines, it is incremented. The minor
coordinate is decremented when the error condition is met, and the error term is
updated accordingly.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme15_claude_sonnet_5_5/2026-12-05_223000_eeb0ceef/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_RASTER_STEP_NEG_SLOPE.sv:21: FAIL: [REQ_RASTER_STEP_NEG_SLOPE] ve slope decrement not exercised
       Time: 2750000 Scope: tb_REQ_RASTER_STEP_NEG_SLOPE.fail
