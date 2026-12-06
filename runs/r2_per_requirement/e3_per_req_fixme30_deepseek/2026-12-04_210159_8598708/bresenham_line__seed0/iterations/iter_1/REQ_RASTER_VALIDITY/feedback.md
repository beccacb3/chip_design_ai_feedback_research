### Requirement Group `[REQ_RASTER_VALIDITY]`
Requirement: In raster_state, the module must update valid_o based on whether the current point
is inside the screen and whether a read was requested or the previous point was
outside. The previously_outside_screen flag must be updated to reflect the current
point's screen status.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_VALIDITY.sv:117: FAIL: [REQ_RASTER_VALIDITY] valid_o mismatch: expected 1, got 0 (read=1, prev_out=0, inside=1)
       Time: 56000 Scope: tb_REQ_RASTER_VALIDITY.check_raster_behavior
