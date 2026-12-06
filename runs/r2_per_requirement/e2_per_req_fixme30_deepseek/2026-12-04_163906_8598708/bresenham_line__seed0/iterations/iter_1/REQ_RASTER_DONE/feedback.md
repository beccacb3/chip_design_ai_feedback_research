### Requirement Group `[REQ_RASTER_DONE]`
Requirement: In raster_state, when the major coordinate has reached its goal and the module is
busy, the module must deassert busy_o and clear valid_o, indicating the line
drawing is complete. The FSM then transitions back to wait_state.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_RASTER_DONE tests...
  Testing line_complete scenario...
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_DONE.sv:135: FAIL: [REQ_RASTER_DONE] major_o should be 5 (goal) for horizontal line, got 0
       Time: 76000 Scope: tb_REQ_RASTER_DONE.test_line_complete
