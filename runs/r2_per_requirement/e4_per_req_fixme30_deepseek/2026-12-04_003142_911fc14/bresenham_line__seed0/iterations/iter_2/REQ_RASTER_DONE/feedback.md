### Requirement Group `[REQ_RASTER_DONE]`
Requirement: In raster_state, when the major coordinate has reached its goal and the module is
busy, the module must deassert busy_o and clear valid_o, indicating the line
drawing is complete. The FSM then transitions back to wait_state.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting test_line_complete
test_line_complete passed
Starting test_line_complete_no_read
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_RASTER_DONE.sv:150: FAIL: [REQ_RASTER_DONE] busy_o still high after line completion without reads
       Time: 366000 Scope: tb_REQ_RASTER_DONE.wait_for_completion_no_read
