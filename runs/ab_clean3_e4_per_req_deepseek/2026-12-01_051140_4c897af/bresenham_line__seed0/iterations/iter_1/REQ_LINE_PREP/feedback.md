### Requirement Group `[REQ_LINE_PREP]`
Requirement: In line_prep_state, the module must determine the major axis of the line. If the
absolute x difference is greater than the absolute y difference, the major axis is
X (x_major_o = 1) and delta_major/delta_minor are set to xdiff/ydiff. Otherwise,
the major axis is Y (x_major_o = 0) and delta_major/delta_minor are set to
ydiff/xdiff. The module then transitions to line_state.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/ab_clean3_e4_per_req_deepseek/2026-12-01_051140_4c897af/bresenham_line__seed0/iterations/iter_0/req_tbs/tb_REQ_LINE_PREP.sv:131: FAIL: [REQ_LINE_PREP] arge_coordinates: valid_o not asserted for first pixel
       Time: 730000 Scope: tb_REQ_LINE_PREP.check_line_prep
