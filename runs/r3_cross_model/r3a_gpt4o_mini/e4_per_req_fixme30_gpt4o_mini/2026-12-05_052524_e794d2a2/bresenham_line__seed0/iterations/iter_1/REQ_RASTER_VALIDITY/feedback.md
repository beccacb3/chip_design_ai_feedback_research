### Requirement Group `[REQ_RASTER_VALIDITY]`
Requirement: In raster_state, the module must update valid_o based on whether the current point
is inside the screen and whether a read was requested or the previous point was
outside. The previously_outside_screen flag must be updated to reflect the current
point's screen status.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_VALIDITY.sv:123: FAIL: [REQ_RASTER_VALIDITY] Expected valid_o = 1, got 0
       Time: 65000 Scope: tb_REQ_RASTER_VALIDITY.perform_test
