### Requirement Group `[REQ_RASTER_VALIDITY]`
Requirement: In raster_state, the module must update valid_o based on whether the current point
is inside the screen and whether a read was requested or the previous point was
outside. The previously_outside_screen flag must be updated to reflect the current
point's screen status.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/ab_clean3_e4_per_req_deepseek/2026-12-01_051140_4c897af/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_VALIDITY.sv:100: FAIL: [REQ_RASTER_VALIDITY] read_inside - DUT not in raster_state
       Time: 66000 Scope: tb_REQ_RASTER_VALIDITY.check_raster_validity
