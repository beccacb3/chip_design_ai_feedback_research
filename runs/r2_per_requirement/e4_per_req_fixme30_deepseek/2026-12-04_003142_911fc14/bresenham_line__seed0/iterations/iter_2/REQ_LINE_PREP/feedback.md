### Requirement Group `[REQ_LINE_PREP]`
Requirement: In line_prep_state, the module must determine the major axis of the line. If the
absolute x difference is greater than the absolute y difference, the major axis is
X (x_major_o = 1) and delta_major/delta_minor are set to xdiff/ydiff. Otherwise,
the major axis is Y (x_major_o = 0) and delta_major/delta_minor are set to
ydiff/xdiff. The module then transitions to line_state.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_LINE_PREP tests...
Test 1 (x_major_selected) passed
Test 2 (y_major_selected) passed
Test 3 (equal_axis_deltas) passed
Test 4 (x_major_negative) passed
Test 5 (y_major_negative) passed
Test 6 (x_major_mixed) passed
Test 7 (y_major_mixed) passed
Test 8 (x_major_large) passed
Test 9 (y_major_large) passed
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/bresenham_line__seed0/iterations/iter_1/req_tbs/tb_REQ_LINE_PREP.sv:99: FAIL: [REQ_LINE_PREP] Test 10: x_major_o = 0, expected 1
       Time: 500000 Scope: tb_REQ_LINE_PREP.check_line_prep
