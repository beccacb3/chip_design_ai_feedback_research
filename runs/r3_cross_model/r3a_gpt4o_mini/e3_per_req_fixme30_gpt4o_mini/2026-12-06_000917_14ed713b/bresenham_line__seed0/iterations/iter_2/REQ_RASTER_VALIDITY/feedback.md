### Requirement Group `[REQ_RASTER_VALIDITY]`
Requirement: In raster_state, the module must update valid_o based on whether the current point
is inside the screen and whether a read was requested or the previous point was
outside. The previously_outside_screen flag must be updated to reflect the current
point's screen status.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_RASTER_VALIDITY.sv:97: FAIL: [REQ_RASTER_VALIDITY] valid_o should be low when previous point is outside and read is requested.
       Time: 50000 Scope: tb_REQ_RASTER_VALIDITY.test_raster_validity
