### Requirement Group `[REQ_RASTER_DONE]`
Requirement: In raster_state, when the major coordinate has reached its goal and the module is
busy, the module must deassert busy_o and clear valid_o, indicating the line
drawing is complete. The FSM then transitions back to wait_state.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test: line_complete
FATAL: /work/runs/ab_clean3_e4_per_req_deepseek/2026-12-01_051140_4c897af/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_RASTER_DONE.sv:93: FAIL: [REQ_RASTER_DONE] DUT never became busy after draw_line_i
       Time: 1066000 Scope: tb_REQ_RASTER_DONE.wait_for_busy
