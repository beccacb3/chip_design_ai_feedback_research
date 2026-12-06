### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
========================================
Starting bresenham_line testbench
========================================
[REQ_RESET] Testing reset behavior...
[REQ_RESET] Reset test PASSED
[REQ_WAIT_STATE] Testing wait_state...
[REQ_WAIT_STATE] x_reversed test PASSED
[REQ_WAIT_STATE] y_reversed test PASSED
[REQ_WAIT_STATE] horizontal_line test PASSED
[REQ_WAIT_STATE] vertical_line test PASSED
[REQ_WAIT_STATE] single_point test PASSED
[REQ_WAIT_STATE] All wait_state tests PASSED
[REQ_LINE_PREP] Testing line_prep_state...
FATAL: /work/runs/r3_cross_model/e4_single_fixme30_deepseek_pro/2026-12-05_190355_eeb0ceef/bresenham_line__seed0/iterations/iter_1/testbench.sv:230: [REQ_LINE_PREP] FAIL: x_major_o not set when |xdiff| > |ydiff|
       Time: 495000 Scope: tb_bresenham_line.test_line_prep
