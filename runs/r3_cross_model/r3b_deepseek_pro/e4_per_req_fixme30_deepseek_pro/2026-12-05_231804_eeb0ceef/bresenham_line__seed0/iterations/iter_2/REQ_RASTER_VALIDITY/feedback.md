### Requirement Group `[REQ_RASTER_VALIDITY]`
Requirement: In raster_state, the module must update valid_o based on whether the current point
is inside the screen and whether a read was requested or the previous point was
outside. The previously_outside_screen flag must be updated to reflect the current
point's screen status.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: read_inside
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_RASTER_VALIDITY.sv:104: FAIL: [REQ_RASTER_VALIDITY] Scenario read_inside_first: valid_o = 0, expected 1
       Time: 70000 Scope: tb_REQ_RASTER_VALIDITY.do_read_and_check
