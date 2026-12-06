### Requirement Group `[REQ_RASTER_DONE]`
Requirement: In raster_state, when the major coordinate has reached its goal and the module is
busy, the module must deassert busy_o and clear valid_o, indicating the line
drawing is complete. The FSM then transitions back to wait_state.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test_line_complete...
test_line_complete PASSED
Running test_line_complete_no_read...
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_RASTER_DONE.sv:181: FAIL: [REQ_RASTER_DONE] line_complete_no_read: Timeout waiting for busy to deassert
       Time: 1195000 Scope: tb_REQ_RASTER_DONE.test_line_complete_no_read
