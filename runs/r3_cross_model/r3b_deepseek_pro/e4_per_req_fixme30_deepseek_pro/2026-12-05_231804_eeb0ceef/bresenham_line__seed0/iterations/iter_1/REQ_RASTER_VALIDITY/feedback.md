### Requirement Group `[REQ_RASTER_VALIDITY]`
Requirement: In raster_state, the module must update valid_o based on whether the current point
is inside the screen and whether a read was requested or the previous point was
outside. The previously_outside_screen flag must be updated to reflect the current
point's screen status.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_VALIDITY.sv:50: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_VALIDITY.sv:86: warning: task definition for "wait_until_raster_state" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_VALIDITY.sv:170: sorry: break statements not supported.
