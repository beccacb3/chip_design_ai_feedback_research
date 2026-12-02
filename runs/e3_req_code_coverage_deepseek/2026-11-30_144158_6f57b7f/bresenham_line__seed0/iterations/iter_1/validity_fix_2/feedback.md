### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
TEST 0: [REQ_RESET] reset_active PASSED
TEST 1: [REQ_RESET] reset_release PASSED
TEST 2: [REQ_WAIT_STATE] draw_started PASSED
TEST 3: [REQ_WAIT_STATE] x_reversed PASSED
TEST 4: [REQ_WAIT_STATE] x_normal PASSED
TEST 5: [REQ_WAIT_STATE] y_reversed PASSED
TEST 6: [REQ_WAIT_STATE] y_normal PASSED
TEST 7: [REQ_WAIT_STATE] horizontal_line PASSED
TEST 8: [REQ_WAIT_STATE] vertical_line PASSED
TEST 9: [REQ_WAIT_STATE] single_point PASSED
TEST 10: [REQ_LINE_PREP] x_major_selected PASSED
TEST 11: [REQ_LINE_PREP] y_major_selected PASSED
TEST 12: [REQ_LINE_PREP] equal_axis_deltas PASSED
FATAL: /Users/yeshulokesh/Desktop/chip_design_ai_feedback_research/runs/e3_req_code_coverage_deepseek/2026-11-30_144158_6f57b7f/bresenham_line__seed0/iterations/iter_1/testbench.sv:241: [REQ_LINE_STATE_INIT] FAIL: major_o not initialized for x_major
       Time: 626000  Scope: tb_bresenham_line.check_line_state_init
