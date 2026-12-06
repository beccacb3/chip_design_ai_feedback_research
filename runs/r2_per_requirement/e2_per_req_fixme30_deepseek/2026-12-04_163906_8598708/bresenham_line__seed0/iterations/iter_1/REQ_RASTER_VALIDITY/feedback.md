### Requirement Group `[REQ_RASTER_VALIDITY]`
Requirement: In raster_state, the module must update valid_o based on whether the current point
is inside the screen and whether a read was requested or the previous point was
outside. The previously_outside_screen flag must be updated to reflect the current
point's screen status.


### compile feedback
Compilation failed:
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_VALIDITY.sv:50: warning: task definition for "reset_dut" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_VALIDITY.sv:81: warning: task definition for "wait_for_raster" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_VALIDITY.sv:107: warning: Static variable initialization requires explicit lifetime in this context.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_VALIDITY.sv:106: warning: task definition for "test_read_inside" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_VALIDITY.sv:136: warning: Static variable initialization requires explicit lifetime in this context.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_VALIDITY.sv:135: warning: task definition for "test_read_outside" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_VALIDITY.sv:159: warning: Static variable initialization requires explicit lifetime in this context.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_VALIDITY.sv:166: syntax error
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_VALIDITY.sv:166: Syntax in assignment statement l-value.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_VALIDITY.sv:174: syntax error
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_VALIDITY.sv:174: Syntax in assignment statement l-value.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_VALIDITY.sv:158: warning: task definition for "test_prev_outside" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_VALIDITY.sv:191: warning: Static variable initialization requires explicit lifetime in this context.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_VALIDITY.sv:190: warning: task definition for "test_prev_inside" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_VALIDITY.sv:214: warning: Static variable initialization requires explicit lifetime in this context.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_VALIDITY.sv:213: warning: task definition for "test_read_not_requested" has an empty port declaration list!
