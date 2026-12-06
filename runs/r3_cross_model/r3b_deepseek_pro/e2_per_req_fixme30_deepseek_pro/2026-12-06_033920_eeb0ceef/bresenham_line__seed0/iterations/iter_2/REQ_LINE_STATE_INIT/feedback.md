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
PASS: [REQ_LINE_STATE_INIT] x_major_init_left_inside check passed
PASS: [REQ_LINE_STATE_INIT] x_major_init_left_outside check passed
PASS: [REQ_LINE_STATE_INIT] y_major_init_left_inside check passed
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_LINE_STATE_INIT.sv:176: FAIL: [REQ_LINE_STATE_INIT] y_major_init_left_outside: valid_o mismatch. Expected 0, got 1
       Time: 235000 Scope: tb_REQ_LINE_STATE_INIT.check_line_state_init
