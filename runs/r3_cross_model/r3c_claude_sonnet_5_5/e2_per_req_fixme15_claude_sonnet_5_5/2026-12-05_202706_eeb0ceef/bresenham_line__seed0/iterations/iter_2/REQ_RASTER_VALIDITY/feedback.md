### Requirement Group `[REQ_RASTER_VALIDITY]`
Requirement: In raster_state, the module must update valid_o based on whether the current point
is inside the screen and whether a read was requested or the previous point was
outside. The previously_outside_screen flag must be updated to reflect the current
point's screen status.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme15_claude_sonnet_5_5/2026-12-05_202706_eeb0ceef/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_RASTER_VALIDITY.sv:20: FAIL: [REQ_RASTER_VALIDITY] pixels not produced after read
       Time: 490000 Scope: tb_REQ_RASTER_VALIDITY.fail
