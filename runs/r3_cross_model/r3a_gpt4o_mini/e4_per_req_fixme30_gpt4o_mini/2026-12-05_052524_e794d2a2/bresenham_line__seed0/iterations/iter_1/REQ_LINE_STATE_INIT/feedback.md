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
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_LINE_STATE_INIT.sv:83: FAIL: [REQ_LINE_STATE_INIT] x_major_o should be 1
       Time: 25000 Scope: tb_REQ_LINE_STATE_INIT.test_x_major_init
