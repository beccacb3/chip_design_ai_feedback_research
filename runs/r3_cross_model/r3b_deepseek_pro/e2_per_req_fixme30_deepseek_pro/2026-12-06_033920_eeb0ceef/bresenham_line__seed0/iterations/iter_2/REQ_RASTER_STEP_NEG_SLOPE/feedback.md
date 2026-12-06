### Requirement Group `[REQ_RASTER_STEP_NEG_SLOPE]`
Requirement: In raster_state, when the minor slope is negative, the module must handle the
major coordinate direction based on the major axis. For y-major lines, the major
coordinate is decremented; for x-major lines, it is incremented. The minor
coordinate is decremented when the error condition is met, and the error term is
updated accordingly.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_RASTER_STEP_NEG_SLOPE.sv:53: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_RASTER_STEP_NEG_SLOPE.sv:125: sorry: break statements not supported.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_RASTER_STEP_NEG_SLOPE.sv:137: warning: task definition for "test_neg_slope_y_major" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_RASTER_STEP_NEG_SLOPE.sv:188: warning: task definition for "test_neg_slope_x_major" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_RASTER_STEP_NEG_SLOPE.sv:237: warning: task definition for "test_neg_slope_inc_minor" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_RASTER_STEP_NEG_SLOPE.sv:279: warning: task definition for "test_neg_slope_no_inc_minor" has an empty port declaration list!
