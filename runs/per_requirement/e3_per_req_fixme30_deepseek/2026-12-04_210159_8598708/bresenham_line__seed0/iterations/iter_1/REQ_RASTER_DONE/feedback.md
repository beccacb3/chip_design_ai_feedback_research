### Requirement Group `[REQ_RASTER_DONE]`
Requirement: In raster_state, when the major coordinate has reached its goal and the module is
busy, the module must deassert busy_o and clear valid_o, indicating the line
drawing is complete. The FSM then transitions back to wait_state.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_RASTER_DONE tests...
  Running line_complete test...
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_DONE.sv:119: FAIL: [REQ_RASTER_DONE] valid_o should be high while busy and reading pixels
       Time: 36000 Scope: tb_REQ_RASTER_DONE.test_line_complete
