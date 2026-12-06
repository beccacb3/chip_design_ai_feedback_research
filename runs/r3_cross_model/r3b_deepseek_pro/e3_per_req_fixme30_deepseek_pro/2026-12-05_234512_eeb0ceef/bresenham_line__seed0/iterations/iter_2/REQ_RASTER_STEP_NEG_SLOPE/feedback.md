### Requirement Group `[REQ_RASTER_STEP_NEG_SLOPE]`
Requirement: In raster_state, when the minor slope is negative, the module must handle the
major coordinate direction based on the major axis. For y-major lines, the major
coordinate is decremented; for x-major lines, it is incremented. The minor
coordinate is decremented when the error condition is met, and the error term is
updated accordingly.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test_neg_slope_y_major...
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_RASTER_STEP_NEG_SLOPE.sv:191: FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: Minor coordinate changed by more than 1. Prev=0, Current=1
       Time: 145000 Scope: tb_REQ_RASTER_STEP_NEG_SLOPE.test_neg_slope_y_major
