### Requirement Group `[REQ_LINE_PREP]`
Requirement: In line_prep_state, the module must determine the major axis of the line. If the
absolute x difference is greater than the absolute y difference, the major axis is
X (x_major_o = 1) and delta_major/delta_minor are set to xdiff/ydiff. Otherwise,
the major axis is Y (x_major_o = 0) and delta_major/delta_minor are set to
ydiff/xdiff. The module then transitions to line_state.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test 1: x_major_selected_horizontal
  x_major_o = 1 (expected 1) - PASS
Running test 2: x_major_selected_steep_x
  x_major_o = 1 (expected 1) - PASS
Running test 3: x_major_selected_negative_slope
  x_major_o = 1 (expected 1) - PASS
Running test 4: y_major_selected_vertical
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_LINE_PREP.sv:130: FAIL: [REQ_LINE_PREP] y_major_selected_vertical: x_major_o = 1, expected 0
       Time: 106000 Scope: tb_REQ_LINE_PREP.check_y_major
