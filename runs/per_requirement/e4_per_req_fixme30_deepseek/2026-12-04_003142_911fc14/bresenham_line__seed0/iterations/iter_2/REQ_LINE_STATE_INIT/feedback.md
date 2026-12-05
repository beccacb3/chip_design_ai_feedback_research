### Requirement Group `[REQ_LINE_STATE_INIT]`
Requirement: In line_state, the module must initialize the output coordinates and the major
goal. If x_major_o is set, major_o is initialized to the integer part of
left_pixel_x, minor_o to the integer part of left_pixel_y, and major_goal to the
integer part of right_pixel_x. Otherwise, major_o is initialized to the integer
part of left_pixel_y, minor_o to the integer part of left_pixel_x, and major_goal
to the integer part of right_pixel_y. The error term eps is cleared, busy_o is set
high, and valid_o is set based on whether the left pixel is inside the screen.
The module then transitions to raster_state.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running Test 1: x_major_init with left_inside
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_LINE_STATE_INIT.sv:67: FAIL: [REQ_LINE_STATE_INIT] Test 1: major_o mismatch. Expected 2, got 0
       Time: 47000 Scope: tb_REQ_LINE_STATE_INIT.check_line_state
