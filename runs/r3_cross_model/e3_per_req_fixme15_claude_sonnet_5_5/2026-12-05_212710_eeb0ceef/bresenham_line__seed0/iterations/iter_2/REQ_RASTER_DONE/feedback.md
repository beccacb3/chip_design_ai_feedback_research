### Requirement Group `[REQ_RASTER_DONE]`
Requirement: In raster_state, when the major coordinate has reached its goal and the module is
busy, the module must deassert busy_o and clear valid_o, indicating the line
drawing is complete. The FSM then transitions back to wait_state.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme15_claude_sonnet_5_5/2026-12-05_212710_eeb0ceef/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_RASTER_DONE.sv:18: FAIL: [REQ_RASTER_DONE] no valid pixel before completion
       Time: 1050000 Scope: tb_REQ_RASTER_DONE.fail
